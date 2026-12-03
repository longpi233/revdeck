package com.obddashboard.obd_dashboard

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.le.BluetoothLeScanner
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.os.Build
import android.os.Handler

/** Scan callbacks and the deadline run on Android's main looper. */
@SuppressLint("MissingPermission")
internal class BleGattScan(
    val id: String?,
    private val scanner: BluetoothLeScanner,
    private val main: Handler,
    private val complete: (List<Candidate>, String?, String?) -> Unit,
) {
    private val devices = linkedMapOf<String, Candidate>()
    private var stopped = false
    private val timeout = Runnable { finish() }
    private val callback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) = record(result)
        override fun onBatchScanResults(results: MutableList<ScanResult>) = results.forEach(::record)
        override fun onScanFailed(errorCode: Int) {
            finish("BLE_SCAN_FAILED", "Bluetooth LE scan failed (code $errorCode)")
        }
    }

    fun start(bonded: Set<BluetoothDevice>) {
        try {
            bonded.asSequence()
                .filter { it.type == BluetoothDevice.DEVICE_TYPE_LE || it.type == BluetoothDevice.DEVICE_TYPE_DUAL }
                .take(MAX_RESULTS)
                .forEach { save(it, null, null) }
            val settings = ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
            // Some documented adapters omit the UART UUID in their advertisements.
            // Keep connectable advertisements as candidates and validate after connecting.
            scanner.startScan(null, settings, callback)
            main.postDelayed(timeout, 4_000)
        } catch (_: SecurityException) {
            finish("BLUETOOTH_PERMISSION", "Bluetooth scan permission is required")
        } catch (error: RuntimeException) {
            finish("BLE_SCAN_FAILED", error.message)
        }
    }

    fun cancel() = finish("CANCELLED", "Bluetooth LE scan cancelled")

    private fun record(result: ScanResult) {
        if (stopped) return
        try {
            if (Build.VERSION.SDK_INT >= 26 && !result.isConnectable) return
            val advertised = result.scanRecord
            val profile = BleGattProfiles.advertised(advertised?.serviceUuids.orEmpty().map { it.uuid })
            save(result.device, advertised?.deviceName, profile)
        } catch (_: SecurityException) {
            finish("BLUETOOTH_PERMISSION", "Bluetooth scan permission is required")
        }
    }

    private fun save(device: BluetoothDevice, advertisedName: String?, profile: BleGattProfile?) {
        val address = device.address
        val previous = devices[address]
        if (previous == null && devices.size == MAX_RESULTS) {
            if (profile == null) return
            val unverified = devices.values.lastOrNull { it.profile == null } ?: return
            devices.remove(unverified.address)
        }
        val name = advertisedName?.takeIf { it.isNotBlank() }
            ?: previous?.name
            ?: device.name?.takeIf { it.isNotBlank() }
            ?: address
        devices[address] = Candidate(device, name, profile ?: previous?.profile)
    }

    private fun finish(code: String? = null, message: String? = null) {
        if (stopped) return
        stopped = true
        main.removeCallbacks(timeout)
        // Permission can be revoked or Bluetooth switched off during a scan.
        runCatching { scanner.stopScan(callback) }
        val found = if (code == null) {
            devices.values.sortedByDescending { it.profile != null }
        } else emptyList()
        complete(found, code, message)
    }

    data class Candidate(val device: BluetoothDevice, val name: String, val profile: BleGattProfile?) {
        val address: String get() = device.address

        fun toMap() = buildMap {
            put("id", address)
            put("name", name)
            put("type", "bleGatt")
            put("address", address)
            profile?.let { put("gattProfile", it.label) }
        }
    }

    private companion object {
        const val MAX_RESULTS = 32
    }
}
