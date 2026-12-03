package com.obddashboard.obd_dashboard

import java.io.IOException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Test

class UsbSerialDriverTest {
    private data class Transfer(
        val type: Int, val request: Int, val value: Int, val index: Int,
        val data: List<Int>?,
    )

    private class ControlPipe(
        private val answer: (Transfer, ByteArray?) -> Int = { _, data -> data?.size ?: 0 },
    ) {
        val calls = mutableListOf<Transfer>()
        val port = SerialSetup { type, request, value, index, data ->
            val call = Transfer(type, request, value, index, data?.map { it.toInt() and 0xff })
            calls.add(call)
            answer(call, data)
        }
    }

    @Test fun ftdiStripsEachPacketIncludingShortAndStatusOnlyPackets() {
        for (size in listOf(64, 512)) {
            val payload = ByteArray(size - 2) { (it % 112).toByte() }
            val status = byteArrayOf(0x7f, 0x7e)
            val short = byteArrayOf(4, 5, 6)
            val multi = status + payload + status + payload + status + short
            val length = stripFtdiStatus(multi, multi.size, size)
            assertArrayEquals(payload + payload + short, multi.copyOf(length))
            val statusOnly = status + payload + status
            assertEquals(payload.size, stripFtdiStatus(statusOnly, statusOnly.size, size))
            val truncated = status + payload + byteArrayOf(0x7f)
            assertThrows(IOException::class.java) {
                stripFtdiStatus(truncated, truncated.size, size)
            }
        }
    }

    @Test fun ftdiUsesLegacyFractionsAndChannelSpecificHighSpeedDivisor() {
        val legacy = ControlPipe()
        legacy.port.ftdi(descriptor(revision = 0x0200, serialIndex = 1), 0x6001, 0, 38400)
        assertEquals(Transfer(0x40, 3, 0xc04e, 0, null), legacy.calls[1])
        val bm = ControlPipe()
        bm.port.ftdi(descriptor(revision = 0x0200), 0x6001, 0, 38400)
        assertEquals(Transfer(0x40, 3, 0xc04e, 0, null), bm.calls[2])
        val am = ControlPipe { call, data ->
            if (call.request == 10) -1 else data?.size ?: 0
        }
        am.port.ftdi(descriptor(revision = 0x0200), 0x6001, 0, 57300)
        assertEquals(Transfer(0x40, 3, 0x8034, 0, null), am.calls[2])
        val highSpeed = ControlPipe()
        highSpeed.port.ftdi(descriptor(revision = 0x0700), 0x6010, 1, 115200)
        assertEquals(Transfer(0x40, 3, 0xc068, 0x0202, null), highSpeed.calls[1])
        val dual = ControlPipe()
        dual.port.ftdi(descriptor(revision = 0x0500), 0x6010, 0, 500000)
        assertEquals(Transfer(0x40, 3, 6, 1, null), dual.calls[1])
    }

    @Test fun cp210xWritesLittleEndianAndRejectsWrongLegacyBaudAndShortWrites() {
        val modern = ControlPipe()
        modern.port.cp210x(1, 500000)
        assertEquals(Transfer(0x41, 0x1e, 0, 1, listOf(0x20, 0xa1, 7, 0)), modern.calls[1])
        val legacy = ControlPipe { call, data ->
            if (call.request == 0x1e) -1 else data?.size ?: 0
        }
        legacy.port.cp210x(0, 115200)
        assertEquals(Transfer(0x41, 1, 32, 0, null), legacy.calls[2])
        assertThrows(IOException::class.java) { legacy.port.cp210x(0, 500000) }
        val short = ControlPipe { call, data ->
            if (call.request == 0x1e) 2 else data?.size ?: 0
        }
        assertThrows(IOException::class.java) { short.port.cp210x(0, 38400) }
        assertFalse(short.calls.any { it.request == 1 })
    }

    @Test fun ch34xProgramsPrescalerForAllOfferedRates() {
        for ((baud, register) in listOf(38400 to 0x6483, 115200 to 0xcc83, 500000 to 0xf483)) {
            for (limited in listOf(true, false)) {
                val pipe = ControlPipe { call, data ->
                    if (call.request == 0x5f) data!![0] = 0x30
                    if (call.request == 0x95 && limited) -1 else data?.size ?: 0
                }
                pipe.port.ch34x(baud)
                assertEquals(Transfer(0x40, 0x9a, 0x1312, register, null), pipe.calls[3])
                assertEquals(Transfer(0x40, 0x9a, 0x2518, 0xc3, null), pipe.calls[4])
            }
        }
    }

    @Test fun pl2303VariantsAndCdcUseEightNOneLineCodingAndDtrRts() {
        val hx = ControlPipe()
        hx.port.pl2303(descriptor(0x0300, 0x0110), 0, 0, 500000)
        assertLineCoding(hx, 0, listOf(0xc0, 2, 0, 0x80))
        val ta = ControlPipe()
        ta.port.pl2303(descriptor(0x0300, 0x0200), 0, 0, 500000)
        assertLineCoding(ta, 0, listOf(0, 3, 0, 0x80))
        val hxn = ControlPipe()
        hxn.port.pl2303(descriptor(0x0400, 0x0200), 0, 0, 500000)
        assertEquals(Transfer(0x40, 0x80, 7, 3, null), hxn.calls[0])
        assertLineCoding(hxn, 0, listOf(0x20, 0xa1, 7, 0))
        val cdc = ControlPipe()
        cdc.port.lineCoding(3, 115200)
        assertLineCoding(cdc, 3, listOf(0, 0xc2, 1, 0))
    }

    @Test fun receiverCanBeCleanedUpAfterTimeoutFailureAndEngineDetach() {
        val registration = ReceiverRegistration()
        assertThrows(IllegalArgumentException::class.java) {
            registration.register { throw IllegalArgumentException("register failed") }
        }
        registration.unregister { error("nothing registered") }
        registration.register {}
        registration.unregister { throw IllegalArgumentException("already removed") }
        registration.unregister { error("already unregistered") }
        registration.register {}
        var unregisters = 0
        registration.unregister { unregisters++ }
        registration.unregister { unregisters++ }
        assertEquals(1, unregisters)
    }

    private fun assertLineCoding(pipe: ControlPipe, iface: Int, baud: List<Int>) {
        assertEquals(
            listOf(
                Transfer(0x21, 0x20, 0, iface, baud + listOf(0, 0, 8)),
                Transfer(0x21, 0x22, 3, iface, null),
            ),
            pipe.calls.takeLast(2),
        )
    }

    private fun descriptor(revision: Int, usb: Int = 0x0200, serialIndex: Int = 0) =
        ByteArray(18).apply {
            this[2] = usb.toByte()
            this[3] = (usb shr 8).toByte()
            this[7] = 64
            this[12] = revision.toByte()
            this[13] = (revision shr 8).toByte()
            this[16] = serialIndex.toByte()
        }
}
