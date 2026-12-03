package com.obddashboard.obd_dashboard

import android.bluetooth.BluetoothDevice
import android.bluetooth.le.BluetoothLeScanner
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanRecord
import android.bluetooth.le.ScanResult
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.mockito.ArgumentCaptor
import org.mockito.ArgumentMatchers.any
import org.mockito.ArgumentMatchers.isNull
import org.mockito.Mockito.mock
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.concurrent.TimeUnit.SECONDS

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [33], manifest = Config.NONE)
class BleGattScanTest {
    private val scanner = mock(BluetoothLeScanner::class.java)
    private val main = Handler(Looper.getMainLooper())
    private val looper = shadowOf(Looper.getMainLooper())
    private val profile = BleGattProfiles.documented.first()
    private val completions = mutableListOf<Pair<List<BleGattScan.Candidate>, String?>>()
    private val scan = BleGattScan("scan", scanner, main) { candidates, code, _ ->
        completions.add(candidates to code)
    }

    @Test
    fun deduplicatesBondedAndScannedDevicesAndFiltersNonConnectableResults() {
        val address = "00:11:22:33:44:55"
        val bonded = device(address)
        val scanned = device(address)
        val callback = start(setOf(bonded))
        callback.onScanResult(1, result(scanned, connectable = true, advertised = true))
        callback.onScanResult(1, result(scanned, connectable = true, advertised = false))
        callback.onScanResult(1, result(device("00:11:22:33:44:66"), connectable = false, advertised = true))
        looper.idleFor(4, SECONDS)

        val (candidates, code) = completions.single()
        val candidate = candidates.single()
        assertEquals(null, code)
        assertEquals(address, candidate.address)
        assertEquals("Advertised OBD", candidate.name)
        assertEquals(profile, candidate.profile)
        assertSame(scanned, candidate.device)
        verify(scanner).stopScan(callback)
    }

    @Test
    fun cancellationStopsScanningOnceAndIgnoresLateCallbacks() {
        val callback = start(emptySet())
        scan.cancel()
        callback.onScanResult(1, result(device("00:11:22:33:44:55"), connectable = true, advertised = true))
        callback.onScanFailed(ScanCallback.SCAN_FAILED_INTERNAL_ERROR)
        looper.idleFor(4, SECONDS)
        scan.cancel()

        val (candidates, code) = completions.single()
        assertEquals("CANCELLED", code)
        assertTrue(candidates.isEmpty())
        verify(scanner).stopScan(callback)
    }

    private fun start(bonded: Set<BluetoothDevice>): ScanCallback {
        scan.start(bonded)
        val captor = ArgumentCaptor.forClass(ScanCallback::class.java)
        verify(scanner).startScan(isNull(), any(), captor.capture())
        return captor.value
    }

    private fun device(address: String): BluetoothDevice = mock(BluetoothDevice::class.java).also {
        `when`(it.address).thenReturn(address)
        `when`(it.type).thenReturn(BluetoothDevice.DEVICE_TYPE_LE)
    }

    private fun result(device: BluetoothDevice, connectable: Boolean, advertised: Boolean): ScanResult =
        mock(ScanResult::class.java).also {
            `when`(it.device).thenReturn(device)
            `when`(it.isConnectable).thenReturn(connectable)
            if (advertised) {
                val record = mock(ScanRecord::class.java)
                `when`(record.deviceName).thenReturn("Advertised OBD")
                `when`(record.serviceUuids).thenReturn(listOf(ParcelUuid(profile.service)))
                `when`(it.scanRecord).thenReturn(record)
            }
        }
}
