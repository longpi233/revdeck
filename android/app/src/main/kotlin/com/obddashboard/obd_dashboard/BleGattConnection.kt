package com.obddashboard.obd_dashboard

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothStatusCodes
import android.content.Context
import android.os.Build
import android.os.Handler
import java.io.Closeable
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

/** A single-use GATT client. Android callbacks post to main before accessing session state. */
@SuppressLint("MissingPermission")
@Suppress("DEPRECATION")
internal class BleGattConnection(
    private val main: Handler,
    private val onSubscribed: () -> Unit,
    private val onReady: () -> Unit,
    private val onFailure: (String, String?) -> Unit,
    private val onBytes: (ByteArray) -> Unit,
) : Closeable {
    private enum class Stage { CONNECTING, DISCOVERING, SUBSCRIBING, NEGOTIATING, READY, CLOSED }

    @Volatile private var gatt: BluetoothGatt? = null
    @Volatile private var notify: BluetoothGattCharacteristic? = null
    private var stage = Stage.CONNECTING
    private var cccd: BluetoothGattDescriptor? = null
    private var tx: BluetoothGattCharacteristic? = null
    private var maxWriteBytes = BleGattProfiles.DEFAULT_WRITE_BYTES
    private val queuedNotifications = AtomicInteger()
    private val inputOverflow = AtomicBoolean()
    private val writes = ArrayDeque<Write>()
    private val mtuTimeout = Runnable { ready(null) }
    private val writeTimeout = Runnable { onFailure("WRITE_TIMEOUT", "Bluetooth LE write timed out") }

    private class Write(
        val chunks: Iterator<ByteArray>,
        val complete: (String?, String?) -> Unit,
    )

    private val callback = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
            dispatch(gatt) {
                if (status != BluetoothGatt.GATT_SUCCESS || newState == BluetoothProfile.STATE_DISCONNECTED) {
                    val code = if (stage == Stage.READY) "DISCONNECTED" else "CONNECT_FAILED"
                    onFailure(code, "Bluetooth LE adapter disconnected (GATT status $status)")
                } else if (newState == BluetoothProfile.STATE_CONNECTED && stage == Stage.CONNECTING) {
                    stage = Stage.DISCOVERING
                    check(gatt.discoverServices()) { "Could not start Bluetooth LE service discovery" }
                }
            }
        }

        override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
            dispatch(gatt) {
                if (stage != Stage.DISCOVERING) return@dispatch
                check(status == BluetoothGatt.GATT_SUCCESS) { "Bluetooth LE service discovery failed ($status)" }
                subscribe(gatt)
            }
        }

        override fun onDescriptorWrite(gatt: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
            dispatch(gatt) {
                if (stage != Stage.SUBSCRIBING || descriptor !== cccd) return@dispatch
                check(status == BluetoothGatt.GATT_SUCCESS) { "Could not subscribe to Bluetooth LE notifications ($status)" }
                stage = Stage.NEGOTIATING
                // CCCD setup finishes the required part of opening. Optional MTU negotiation
                // has its own deadline, even when setup used most of the connect budget.
                onSubscribed()
                if (gatt.requestMtu(247)) main.postDelayed(mtuTimeout, 1_000)
                else ready(null)
            }
        }

        override fun onMtuChanged(gatt: BluetoothGatt, mtu: Int, status: Int) {
            dispatch(gatt) { ready(mtu.takeIf { status == BluetoothGatt.GATT_SUCCESS }) }
        }

        override fun onCharacteristicWrite(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, status: Int) {
            dispatch(gatt, "WRITE_FAILED") {
                if (stage != Stage.READY || characteristic !== tx || writes.isEmpty()) return@dispatch
                main.removeCallbacks(writeTimeout)
                check(status == BluetoothGatt.GATT_SUCCESS) { "Bluetooth LE characteristic write failed ($status)" }
                if (!writes.first().chunks.hasNext()) writes.removeFirst().complete(null, null)
                sendNextChunk()
            }
        }

        override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
            if (Build.VERSION.SDK_INT < 33) {
                characteristic.value?.let { receive(gatt, characteristic, it) }
            }
        }

        override fun onCharacteristicChanged(
            gatt: BluetoothGatt,
            characteristic: BluetoothGattCharacteristic,
            value: ByteArray,
        ) = receive(gatt, characteristic, value)
    }

    fun open(context: Context, device: BluetoothDevice) {
        attempt("CONNECT_FAILED") {
            // Callbacks post even if Android invokes them before connectGatt returns.
            gatt = checkNotNull(device.connectGatt(context, false, callback, BluetoothDevice.TRANSPORT_LE)) {
                "Could not open Bluetooth LE GATT client"
            }
        }
    }

    private fun subscribe(gatt: BluetoothGatt) {
        for (service in gatt.services) {
            val profile = BleGattProfiles.match(service.uuid, service.characteristics.map { it.uuid }) ?: continue
            val rx = service.getCharacteristic(profile.notify)
            val write = service.getCharacteristic(profile.write)
            val descriptor = rx.getDescriptor(CCCD_UUID) ?: continue
            if (rx.properties and BluetoothGattCharacteristic.PROPERTY_NOTIFY == 0) continue
            if (write.properties and WRITE_PROPERTIES == 0) continue

            tx = write
            cccd = descriptor
            stage = Stage.SUBSCRIBING
            notify = rx
            check(gatt.setCharacteristicNotification(rx, true) && writeCccd(gatt, descriptor)) {
                "Could not enable Bluetooth LE notifications"
            }
            return
        }
        onFailure("UNSUPPORTED_GATT_PROFILE", "Adapter has no supported BLE OBD GATT serial profile")
    }

    private fun writeCccd(gatt: BluetoothGatt, descriptor: BluetoothGattDescriptor): Boolean {
        val value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
        return if (Build.VERSION.SDK_INT >= 33) {
            gatt.writeDescriptor(descriptor, value) == BluetoothStatusCodes.SUCCESS
        } else {
            descriptor.setValue(value) && gatt.writeDescriptor(descriptor)
        }
    }

    private fun ready(mtu: Int?) {
        if (stage != Stage.NEGOTIATING) return
        main.removeCallbacks(mtuTimeout)
        maxWriteBytes = BleGattProfiles.maxWriteBytes(mtu)
        stage = Stage.READY
        onReady()
    }

    fun write(bytes: ByteArray, complete: (String?, String?) -> Unit) {
        check(stage == Stage.READY) { "Bluetooth LE adapter is not connected" }
        if (writes.size == MAX_QUEUED_WRITES) {
            complete("WRITE_QUEUE_FULL", "Bluetooth LE write queue is full")
            return
        }
        writes.addLast(Write(BleGattProfiles.chunk(bytes, maxWriteBytes).iterator(), complete))
        if (writes.size == 1) attempt("WRITE_FAILED", ::sendNextChunk)
    }

    private fun sendNextChunk() {
        val write = writes.firstOrNull() ?: return
        val client = checkNotNull(gatt)
        val characteristic = checkNotNull(tx)
        val value = write.chunks.next()
        val writeType = if (characteristic.properties and BluetoothGattCharacteristic.PROPERTY_WRITE != 0) {
            BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
        } else {
            BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        }
        val accepted = if (Build.VERSION.SDK_INT >= 33) {
            client.writeCharacteristic(characteristic, value, writeType) == BluetoothStatusCodes.SUCCESS
        } else {
            characteristic.writeType = writeType
            characteristic.setValue(value) && client.writeCharacteristic(characteristic)
        }
        check(accepted) { "Android rejected the Bluetooth LE characteristic write" }
        main.postDelayed(writeTimeout, 3_000)
    }

    private fun receive(client: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) {
        if (gatt !== client || notify !== characteristic || inputOverflow.get() || value.isEmpty()) return
        if (value.size > MAX_NOTIFICATION_BYTES) {
            failInput(client)
            return
        }
        if (queuedNotifications.incrementAndGet() > MAX_QUEUED_NOTIFICATIONS) {
            queuedNotifications.decrementAndGet()
            failInput(client)
            return
        }
        val bytes = value.copyOf()
        main.post {
            queuedNotifications.decrementAndGet()
            if (gatt === client) onBytes(bytes)
        }
    }

    private fun failInput(client: BluetoothGatt) {
        if (inputOverflow.compareAndSet(false, true)) {
            dispatch(client) { onFailure("DISCONNECTED", "Bluetooth LE input exceeded budget") }
        }
    }

    private fun dispatch(client: BluetoothGatt, code: String = "CONNECT_FAILED", action: () -> Unit) {
        main.post { if (gatt === client) attempt(code, action) }
    }

    private fun attempt(code: String, action: () -> Unit) {
        try {
            action()
        } catch (_: SecurityException) {
            onFailure("BLUETOOTH_PERMISSION", "Bluetooth connect permission is required")
        } catch (error: RuntimeException) {
            onFailure(code, error.message)
        }
    }

    override fun close() = close("CANCELLED", "Bluetooth LE session closed")

    fun close(code: String, message: String?) {
        stage = Stage.CLOSED
        val client = gatt
        gatt = null
        notify = null
        cccd = null
        tx = null
        main.removeCallbacks(mtuTimeout)
        main.removeCallbacks(writeTimeout)
        if (client != null) {
            runCatching { client.disconnect() }
            runCatching { client.close() }
        }
        while (writes.isNotEmpty()) writes.removeFirst().complete(code, message)
    }

    private companion object {
        val CCCD_UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
        const val WRITE_PROPERTIES = BluetoothGattCharacteristic.PROPERTY_WRITE or
            BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE
        const val MAX_QUEUED_NOTIFICATIONS = 32
        const val MAX_NOTIFICATION_BYTES = 512
        const val MAX_QUEUED_WRITES = 32
    }
}
