package com.obddashboard.obd_dashboard

import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothGattService
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothStatusCodes
import android.os.Build
import android.os.Handler
import android.os.Looper
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.mockito.ArgumentCaptor
import org.mockito.ArgumentMatchers.any
import org.mockito.ArgumentMatchers.eq
import org.mockito.Mockito.mock
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.UUID
import java.util.concurrent.TimeUnit.MILLISECONDS

@Suppress("DEPRECATION")
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28, 33], manifest = Config.NONE)
class BleGattConnectionTest {
    private val main = Handler(Looper.getMainLooper())
    private val looper = shadowOf(Looper.getMainLooper())
    private val gatt = mock(BluetoothGatt::class.java)
    private val device = mock(BluetoothDevice::class.java)
    private val profile = BleGattProfiles.documented.first()
    private val rx = BluetoothGattCharacteristic(profile.notify, BluetoothGattCharacteristic.PROPERTY_NOTIFY, 0)
    private val tx = BluetoothGattCharacteristic(profile.write, BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE, 0)
    private val cccd = BluetoothGattDescriptor(
        UUID.fromString("00002902-0000-1000-8000-00805f9b34fb"),
        BluetoothGattDescriptor.PERMISSION_WRITE,
    )
    private val packets = mutableListOf<List<Byte>>()
    private val chunks = mutableListOf<List<Byte>>()
    private val failures = mutableListOf<String>()
    private val completions = mutableListOf<String?>()
    private var subscribed = false
    private var ready = 0
    private val connection = BleGattConnection(
        main,
        onSubscribed = { subscribed = true },
        onReady = { ready++ },
        onFailure = ::fail,
        onBytes = { packets.add(it.toList()) },
    )
    private lateinit var callback: BluetoothGattCallback

    @Before
    fun open() {
        val context = RuntimeEnvironment.getApplication()
        `when`(device.connectGatt(eq(context), eq(false), any(BluetoothGattCallback::class.java),
            eq(BluetoothDevice.TRANSPORT_LE))).thenReturn(gatt)
        val service = BluetoothGattService(profile.service, BluetoothGattService.SERVICE_TYPE_PRIMARY)
        rx.addDescriptor(cccd)
        service.addCharacteristic(rx)
        service.addCharacteristic(tx)
        `when`(gatt.services).thenReturn(listOf(service))
        `when`(gatt.discoverServices()).thenReturn(true)
        `when`(gatt.setCharacteristicNotification(rx, true)).thenReturn(true)
        `when`(gatt.requestMtu(247)).thenReturn(true)
        if (Build.VERSION.SDK_INT >= 33) {
            `when`(gatt.writeDescriptor(eq(cccd), any(ByteArray::class.java))).thenAnswer {
                assertEquals(listOf<Byte>(1, 0), it.getArgument<ByteArray>(1).toList())
                BluetoothStatusCodes.SUCCESS
            }
            `when`(gatt.writeCharacteristic(eq(tx), any(ByteArray::class.java),
                eq(BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE))).thenAnswer {
                chunks.add(it.getArgument<ByteArray>(1).toList())
                BluetoothStatusCodes.SUCCESS
            }
        } else {
            `when`(gatt.writeDescriptor(cccd)).thenAnswer {
                assertEquals(listOf<Byte>(1, 0), cccd.value.toList())
                true
            }
            `when`(gatt.writeCharacteristic(tx)).thenAnswer {
                assertEquals(BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE, tx.writeType)
                chunks.add(tx.value.toList())
                true
            }
        }
        connection.open(context, device)
        val captor = ArgumentCaptor.forClass(BluetoothGattCallback::class.java)
        verify(device).connectGatt(eq(context), eq(false), captor.capture(), eq(BluetoothDevice.TRANSPORT_LE))
        callback = captor.value
        callback.onConnectionStateChange(gatt, BluetoothGatt.GATT_SUCCESS, BluetoothProfile.STATE_CONNECTED)
        callback.onServicesDiscovered(gatt, BluetoothGatt.GATT_SUCCESS)
        looper.idle()
    }

    @After
    fun close() = connection.close()

    @Test
    fun notificationsUseOneOverloadAndCopyTheCallbackBytes() {
        subscribe()
        val legacy = byteArrayOf(1)
        rx.value = legacy
        callback.onCharacteristicChanged(gatt, rx)
        legacy[0] = 9
        if (Build.VERSION.SDK_INT >= 33) {
            val modern = byteArrayOf(2)
            callback.onCharacteristicChanged(gatt, rx, modern)
            modern[0] = 9
        }
        looper.idle()
        assertEquals(listOf(listOf<Byte>(if (Build.VERSION.SDK_INT >= 33) 2 else 1)), packets)
    }

    @Test
    fun missingMtuCallbackFallsBackAndSerializesWritesByChunk() {
        subscribe()
        assertEquals(0, ready)
        looper.idleFor(1_000, MILLISECONDS)
        assertEquals(1, ready)
        // A late MTU callback must leave the established fallback in place.
        mtuChanged(BluetoothGatt.GATT_SUCCESS)
        val payload = ByteArray(21) { it.toByte() }.toList()
        write(payload.toByteArray())
        write(byteArrayOf(42))
        assertEquals(listOf(payload.take(20)), chunks)
        writeCompleted()
        assertEquals(listOf(payload.take(20), payload.drop(20)), chunks)
        assertTrue(completions.isEmpty())
        writeCompleted()
        assertEquals(listOf<Byte>(42), chunks.last())
        assertEquals(listOf<String?>(null), completions)
        writeCompleted()
        assertEquals(listOf<String?>(null, null), completions)
        looper.idleFor(3_000, MILLISECONDS)
        assertTrue(failures.isEmpty())
    }

    @Test
    fun failedMtuCallbackOpensImmediatelyWithDefaultPayload() {
        subscribe()
        mtuChanged(BluetoothGatt.GATT_FAILURE)
        assertEquals(1, ready)
        write(ByteArray(21))
        assertEquals(20, chunks.single().size)
    }

    @Test
    fun rejectedMtuRequestOpensImmediatelyWithDefaultPayload() {
        `when`(gatt.requestMtu(247)).thenReturn(false)
        subscribe()
        assertEquals(1, ready)
        write(ByteArray(21))
        assertEquals(20, chunks.single().size)
    }

    @Test
    fun stalledWriteCompletesBothWaitingWritesAndIgnoresLateCallback() {
        subscribe()
        mtuChanged(BluetoothGatt.GATT_SUCCESS)
        write(ByteArray(21))
        write(byteArrayOf(1))
        assertEquals(21, chunks.single().size)
        looper.idleFor(3_000, MILLISECONDS)
        assertEquals(listOf("WRITE_TIMEOUT"), failures)
        assertEquals(listOf("WRITE_TIMEOUT", "WRITE_TIMEOUT"), completions)
        verify(gatt).disconnect()
        verify(gatt).close()
        writeCompleted()
        assertEquals(1, chunks.size)
    }

    @Test
    fun disconnectCompletesWaitingWritesAndClearsWriteTimeout() {
        subscribe()
        mtuChanged(BluetoothGatt.GATT_SUCCESS)
        write(byteArrayOf(1))
        write(byteArrayOf(2))
        callback.onConnectionStateChange(gatt, BluetoothGatt.GATT_SUCCESS, BluetoothProfile.STATE_DISCONNECTED)
        looper.idle()
        assertEquals(listOf("DISCONNECTED", "DISCONNECTED"), completions)
        looper.idleFor(3_000, MILLISECONDS)
        assertEquals(listOf("DISCONNECTED"), failures)
        verify(gatt).close()
    }

    private fun subscribe() {
        assertTrue(!subscribed)
        callback.onDescriptorWrite(gatt, cccd, BluetoothGatt.GATT_SUCCESS)
        looper.idle()
        assertTrue(subscribed)
    }

    private fun mtuChanged(status: Int) {
        callback.onMtuChanged(gatt, 247, status)
        looper.idle()
    }

    private fun write(bytes: ByteArray) = connection.write(bytes) { code, _ -> completions.add(code) }

    private fun writeCompleted() {
        callback.onCharacteristicWrite(gatt, tx, BluetoothGatt.GATT_SUCCESS)
        looper.idle()
    }

    private fun fail(code: String, message: String?) {
        failures.add(code)
        connection.close(code, message)
    }
}
