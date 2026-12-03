package com.obddashboard.obd_dashboard

import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.SystemClock
import java.io.IOException
import java.util.concurrent.locks.ReentrantReadWriteLock
import kotlin.concurrent.read
import kotlin.concurrent.write
import kotlin.math.abs
import kotlin.math.roundToInt

private enum class Chip(val label: String) {
    FTDI("FTDI"), CP210X("CP210x"), CH34X("CH340/CH341"),
    PL2303("PL2303"), ACM("CDC-ACM");
}

private val ftdiProducts = setOf(0x6001, 0x6010, 0x6011, 0x6014, 0x6015)
private val cp210xProducts = setOf(0x8665, 0xea60, 0xea61, 0xea63, 0xea70, 0xea71, 0xea7a, 0xea7b)
private val ch34xProducts = setOf(0x5523, 0x7522, 0x7523)
private val pl2303Products = setOf(0x2303, 0x2304, 0x23a3, 0x23b3, 0x23c3, 0x23d3, 0x23e3, 0x23f3)
private val usbBaudRates = setOf(9600, 19200, 38400, 57600, 115200, 230400, 500000)
internal fun isSupportedUsbBaudRate(rate: Int) = rate in usbBaudRates

private fun UsbDevice.interfaces() = List(interfaceCount, ::getInterface)

private fun UsbInterface.isAcmControl() =
    interfaceClass == UsbConstants.USB_CLASS_COMM && interfaceSubclass == 2

private data class BulkPort(
    val iface: UsbInterface,
    val input: UsbEndpoint,
    val output: UsbEndpoint,
)

private fun UsbInterface.bulkPort(): BulkPort? {
    val endpoints = List(endpointCount, ::getEndpoint)
        .filter { it.type == UsbConstants.USB_ENDPOINT_XFER_BULK && it.maxPacketSize > 0 }
    return BulkPort(
        this,
        endpoints.firstOrNull { it.direction == UsbConstants.USB_DIR_IN } ?: return null,
        endpoints.firstOrNull { it.direction == UsbConstants.USB_DIR_OUT } ?: return null,
    )
}

private fun chip(device: UsbDevice): Chip? {
    val interfaces = device.interfaces()
    val hasBulk = interfaces.any { it.bulkPort() != null }
    if (!hasBulk) return null
    return when (device.vendorId) {
        0x0403 -> Chip.FTDI.takeIf { device.productId in ftdiProducts }
        0x10C4 -> Chip.CP210X.takeIf { device.productId in cp210xProducts }
        0x1A86 -> Chip.CH34X.takeIf { device.productId in ch34xProducts }
        0x067B -> Chip.PL2303.takeIf { device.productId in pl2303Products }
        else -> null
    } ?: Chip.ACM.takeIf {
        interfaces.any { it.isAcmControl() } && interfaces.any {
            (it.interfaceClass == UsbConstants.USB_CLASS_CDC_DATA || it.isAcmControl()) &&
                it.bulkPort() != null
        }
    }
}

fun identifyChipFamily(device: UsbDevice): String? = chip(device)?.label

fun isSupportedObdUsbDevice(device: UsbDevice): Boolean = chip(device) != null

/** A single UART with one reader and one writer. Closing excludes native USB calls. */
class UsbSerialPort {
    private val io = ReentrantReadWriteLock()
    private var connection: UsbDeviceConnection? = null
    private val claimed = mutableListOf<UsbInterface>()
    private lateinit var port: BulkPort
    private var ftdiBuffer: ByteArray? = null
    private var ftdiOffset = 0
    private var ftdiLength = 0
    @Volatile private var closing = false

    internal fun cancel() {
        closing = true
    }

    fun open(usbManager: UsbManager, device: UsbDevice, baudRate: Int) = io.write {
        check(!closing && connection == null) { "USB serial port is closed or already open" }
        require(isSupportedUsbBaudRate(baudRate)) { "Unsupported USB baud rate" }
        val family = chip(device) ?: throw IOException("Unsupported USB serial adapter")
        val usb = usbManager.openDevice(device) ?: throw IOException("Could not open USB adapter")
        connection = usb
        try {
            val interfaces = device.interfaces()
            val control = if (family == Chip.ACM) {
                val (acmControl, acmPort) = acmInterfaces(interfaces, usb.rawDescriptors)
                port = acmPort
                acmControl
            } else {
                // Multi-UART adapters use the first serial interface.
                port = interfaces.firstNotNullOf { it.bulkPort() }
                port.iface
            }
            claim(usb, control)
            if (port.iface.id != control.id) claim(usb, port.iface)
            val setup = SerialSetup { type, request, value, index, data ->
                check(!closing) { "USB serial port closed" }
                usb.controlTransfer(type, request, value, index, data, data?.size ?: 0, 500)
            }
            when (family) {
                Chip.FTDI -> {
                    setup.ftdi(usb.rawDescriptors, device.productId, control.id, baudRate)
                    val packetSize = port.input.maxPacketSize
                    require(packetSize > 2) { "Invalid FTDI packet size" }
                    ftdiBuffer = ByteArray(maxOf(1, 512 / packetSize) * packetSize)
                }
                Chip.CP210X -> setup.cp210x(control.id, baudRate)
                Chip.CH34X -> setup.ch34x(baudRate)
                Chip.PL2303 -> setup.pl2303(
                    usb.rawDescriptors, device.deviceClass, control.id, baudRate,
                )
                Chip.ACM -> setup.lineCoding(control.id, baudRate)
            }
        } catch (error: Exception) {
            release()
            throw error
        }
    }

    private fun claim(usb: UsbDeviceConnection, iface: UsbInterface) {
        if (!usb.claimInterface(iface, true)) {
            throw IOException("Could not claim USB interface ${iface.id}")
        }
        claimed.add(iface)
        if (iface.alternateSetting != 0 && !usb.setInterface(iface)) {
            throw IOException("Could not set USB interface ${iface.id} alternate setting")
        }
    }

    fun read(buffer: ByteArray, timeoutMs: Int): Int = io.read {
        require(timeoutMs > 0)
        if (closing) return@read -1
        val usb = connection ?: throw IOException("USB serial port is closed")
        if (buffer.isEmpty()) return@read 0

        val ftdi = ftdiBuffer
        if (ftdi == null) return@read bulkRead(usb, buffer, timeoutMs)
        if (ftdiOffset == ftdiLength) {
            val count = bulkRead(usb, ftdi, timeoutMs)
            if (count <= 0) return@read count
            ftdiOffset = 0
            ftdiLength = stripFtdiStatus(ftdi, count, port.input.maxPacketSize)
        }
        val count = minOf(buffer.size, ftdiLength - ftdiOffset)
        ftdi.copyInto(buffer, 0, ftdiOffset, ftdiOffset + count)
        ftdiOffset += count
        count
    }

    private fun bulkRead(usb: UsbDeviceConnection, buffer: ByteArray, timeoutMs: Int): Int {
        val start = SystemClock.elapsedRealtime()
        val count = usb.bulkTransfer(port.input, buffer, minOf(buffer.size, 16384), timeoutMs)
        if (closing) return -1
        if (count >= 0) return count
        // Android reports both timeout and I/O errors as -1. An immediate failure
        // should terminate the session rather than spinning on a dead endpoint.
        if (SystemClock.elapsedRealtime() - start < timeoutMs / 2) {
            throw IOException("USB serial read failed")
        }
        return 0
    }

    fun write(bytes: ByteArray, timeoutMs: Int) = io.read {
        require(timeoutMs > 0)
        val usb = connection ?: throw IOException("USB serial port is closed")
        val deadline = SystemClock.elapsedRealtime() + timeoutMs
        var offset = 0
        while (offset < bytes.size) {
            if (closing) throw IOException("USB serial port is closed")
            val remaining = deadline - SystemClock.elapsedRealtime()
            if (remaining <= 0) throw IOException("USB serial write timed out")
            val count = usb.bulkTransfer(
                port.output, bytes, offset, minOf(bytes.size - offset, 16384), remaining.toInt(),
            )
            if (count <= 0) throw IOException("USB serial write failed")
            offset += count
        }
    }

    fun close() {
        cancel()
        io.write { release() }
    }

    private fun release() {
        val usb = connection ?: return
        connection = null
        try {
            for (iface in claimed.asReversed()) usb.releaseInterface(iface)
        } finally {
            claimed.clear()
            usb.close()
        }
    }
}

private fun acmInterfaces(
    interfaces: List<UsbInterface>,
    descriptors: ByteArray,
): Pair<UsbInterface, BulkPort> {
    val controls = interfaces.filter { it.isAcmControl() }
    val data = interfaces.filter { it.interfaceClass == UsbConstants.USB_CLASS_CDC_DATA }
        .mapNotNull { it.bulkPort() }
    // A CDC Union functional descriptor associates control and data interfaces.
    var offset = 0
    while (offset + 2 <= descriptors.size) {
        val length = descriptors.u8(offset)
        if (length < 2 || offset + length > descriptors.size) break
        if (length >= 5 && descriptors.u8(offset + 1) == 0x24 &&
            descriptors.u8(offset + 2) == 0x06
        ) {
            val control = controls.firstOrNull { it.id == descriptors.u8(offset + 3) }
            for (slave in offset + 4 until offset + length) {
                val port = data.firstOrNull { it.iface.id == descriptors.u8(slave) }
                if (control != null && port != null) return control to port
            }
        }
        offset += length
    }
    for (control in controls) control.bulkPort()?.let { return control to it }
    val control = controls.singleOrNull()
    if (control != null && data.map { it.iface.id }.distinct().size == 1) {
        return control to data.first()
    }
    throw IOException("Could not identify a CDC-ACM control/data pair")
}

private fun ByteArray.u8(offset: Int) = get(offset).toInt() and 0xff
private fun ByteArray.u16(offset: Int) = u8(offset) or (u8(offset + 1) shl 8)
private fun Int.le32() = ByteArray(4) { (this ushr (8 * it)).toByte() }

/** Compacts the payload in place, preserving every packet boundary before copying. */
internal fun stripFtdiStatus(buffer: ByteArray, count: Int, packetSize: Int): Int {
    var length = 0
    for (start in 0 until count step packetSize) {
        val end = minOf(start + packetSize, count)
        if (end - start < 2) throw IOException("Incomplete FTDI status header")
        buffer.copyInto(buffer, length, start + 2, end)
        length += end - start - 2
    }
    return length
}

internal class SerialSetup(
    private val transfer: (type: Int, request: Int, value: Int, index: Int, data: ByteArray?) -> Int,
) {
    private fun out(type: Int, request: Int, value: Int, index: Int, data: ByteArray? = null) {
        if (transfer(type, request, value, index, data) != (data?.size ?: 0)) {
            throw IOException("USB serial setup failed (request 0x${request.toString(16)})")
        }
    }

    private fun vendorRead(request: Int, value: Int, size: Int): ByteArray = ByteArray(size).also {
        if (transfer(0xc0, request, value, 0, it) != size) {
            throw IOException("USB serial probe failed (request 0x${request.toString(16)})")
        }
    }

    fun ftdi(descriptor: ByteArray, productId: Int, iface: Int, baud: Int) {
        if (descriptor.size < 18) throw IOException("Incomplete FTDI device descriptor")
        val revision = descriptor.u16(12)
        val highSpeed = revision in 0x0700..0x0900 || productId == 0x6014
        val channel = if (highSpeed || revision == 0x0500 || revision == 0x1000) {
            iface + 1
        } else {
            0
        }
        // FTDI encodes the fractional part in eighths using a non-linear bit map.
        val clock = if (highSpeed) 12_000_000 else 3_000_000
        val eighths = (8.0 * clock / baud).roundToInt()
        val am = revision == 0x0200 &&
            (descriptor.u8(16) != 0 || transfer(0xc0, 10, 0, channel, ByteArray(1)) != 1)
        val fraction = eighths % 8
        val fractionBits = if (am) {
            // FT232AM only implements 0, 1/8, 1/4 and 1/2 fractions.
            intArrayOf(0, 3, 2, 2, 1, 1, 1, 0)
        } else {
            intArrayOf(0, 3, 2, 4, 1, 5, 6, 7)
        }
        val integer = (eighths + if (am && fraction == 7) 1 else 0) / 8
        val divisor = integer or (fractionBits[fraction] shl 14) or
            (if (highSpeed) 0x20000 else 0)
        val divisorHigh = divisor ushr 16
        val baudIndex = if (channel == 0) divisorHigh else (divisorHigh shl 8) or channel
        out(0x40, 0, 0, channel) // RESET
        out(0x40, 3, divisor and 0xffff, baudIndex)
        out(0x40, 4, 8, channel) // 8N1
        out(0x40, 2, 0, channel) // Flow control off
        out(0x40, 1, 0x0303, channel) // DTR + RTS
    }

    fun cp210x(iface: Int, baud: Int) {
        out(0x41, 0x00, 1, iface) // IFC_ENABLE
        val written = transfer(0x41, 0x1e, 0, iface, baud.le32())
        if (written < 0) {
            val divisor = (3_686_400.0 / baud).roundToInt()
            if (abs(3_686_400.0 / divisor - baud) > baud * 0.03) {
                throw IOException("Legacy CP210x cannot set $baud baud accurately")
            }
            out(0x41, 0x01, divisor, iface) // Legacy SET_BAUDDIV
        } else if (written != 4) {
            throw IOException("Incomplete CP210x baud rate transfer")
        }
        out(0x41, 0x03, 0x0800, iface) // SET_LINE_CTL: 8N1
        out(0x41, 0x07, 0x0303, iface) // SET_MHS: DTR + RTS
    }

    fun ch34x(baud: Int) {
        val revision = vendorRead(0x5f, 0, 2).u8(0)
        out(0x40, 0xa1, 0, 0) // SERIAL_INIT (8N1 default on older CH341)
        val limitedPrescaler = transfer(0xc0, 0x95, 0x05, 0, ByteArray(2)) < 0
        var bestError = Double.POSITIVE_INFINITY
        var speedRegister = 0
        // Try the available UART clock divisors, preferring the normal clock on ties.
        for (fastClock in 0..1) {
            for (prescaler in 0..3) {
                if (limitedPrescaler && prescaler < 3 && fastClock == 1) continue
                val clock = 48_000_000.0 / (1 shl (12 - 3 * prescaler - fastClock))
                val minimum = if (fastClock == 0) 2 else 9
                val divider = (clock / baud).roundToInt().coerceIn(minimum, 256)
                val error = abs(clock / divider - baud)
                if (error < bestError) {
                    bestError = error
                    speedRegister = ((256 - divider) shl 8) or (fastClock shl 2) or prescaler
                }
            }
        }
        if (revision > 0x27) speedRegister = speedRegister or 0x80 // Send short RX packets
        out(0x40, 0x9a, 0x1312, speedRegister)
        if (revision >= 0x30) out(0x40, 0x9a, 0x2518, 0xc3) // RX/TX enabled, 8N1
        out(0x40, 0xa4, 0xff9f, 0) // Active-low DTR + RTS
    }

    fun pl2303(descriptor: ByteArray, deviceClass: Int, iface: Int, baud: Int) {
        if (descriptor.size < 18) throw IOException("Incomplete PL2303 device descriptor")
        val revision = descriptor.u16(12)
        val legacy = deviceClass == UsbConstants.USB_CLASS_COMM || descriptor.u8(7) != 64
        val usb2 = descriptor.u16(2) >= 0x0200
        val taOrTb = !legacy && usb2 && (revision == 0x0300 || revision == 0x0500) &&
            transfer(0xc0, 0x01, 0x8080, 0, ByteArray(1)) == 1
        val hxn = !legacy && usb2 && !taOrTb
        if (hxn) {
            out(0x40, 0x80, 0x07, 0x03) // Reset upstream and downstream pipes
        } else {
            vendorRead(0x01, 0x8484, 1)
            out(0x40, 0x01, 0x0404, 0)
            vendorRead(0x01, 0x8484, 1)
            vendorRead(0x01, 0x8383, 1)
            vendorRead(0x01, 0x8484, 1)
            out(0x40, 0x01, 0x0404, 1)
            vendorRead(0x01, 0x8484, 1)
            vendorRead(0x01, 0x8383, 1)
            out(0x40, 0x01, 0, 1)
            out(0x40, 0x01, 1, 0)
            out(0x40, 0x01, 2, if (legacy) 0x24 else 0x44)
            if (!legacy) {
                out(0x40, 0x01, 8, 0)
                out(0x40, 0x01, 9, 0)
            }
        }
        val encodedBaud = when {
            baud != 500000 || hxn -> baud
            taOrTb -> 0x80000000.toInt() or 768
            else -> 0x80000000.toInt() or (1 shl 9) or 192
        }
        lineCoding(iface, encodedBaud)
    }

    fun lineCoding(iface: Int, encodedBaud: Int) {
        out(0x21, 0x20, 0, iface, encodedBaud.le32() + byteArrayOf(0, 0, 8))
        out(0x21, 0x22, 3, iface) // DTR + RTS
    }
}
