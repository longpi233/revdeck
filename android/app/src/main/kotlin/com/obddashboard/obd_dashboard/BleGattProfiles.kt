package com.obddashboard.obd_dashboard

import java.util.UUID

internal data class BleGattProfile(
    val service: UUID,
    val notify: UUID,
    val write: UUID,
    val label: String,
)

internal object BleGattProfiles {
    const val DEFAULT_WRITE_BYTES = 20
    const val MAX_WRITE_BYTES = 512

    val documented = listOf(
        profile(
            "0000fff0-0000-1000-8000-00805f9b34fb",
            "0000fff1-0000-1000-8000-00805f9b34fb",
            "0000fff2-0000-1000-8000-00805f9b34fb",
            "FFF0",
        ),
        profile(
            "0000ffe0-0000-1000-8000-00805f9b34fb",
            "0000ffe1-0000-1000-8000-00805f9b34fb",
            "0000ffe1-0000-1000-8000-00805f9b34fb",
            "FFE0",
        ),
        profile(
            "e7810a71-73ae-499d-8c15-faa9aef0c3f2",
            "bef8d6c9-9c21-4c9e-b632-bd58c1009f9f",
            "bef8d6c9-9c21-4c9e-b632-bd58c1009f9f",
            "ISSC/Microchip",
        ),
        profile(
            "6e400001-b5a3-f393-e0a9-e50e24dcca9e",
            "6e400003-b5a3-f393-e0a9-e50e24dcca9e",
            "6e400002-b5a3-f393-e0a9-e50e24dcca9e",
            "Nordic UART",
        ),
    )

    fun advertised(services: Collection<UUID>): BleGattProfile? =
        documented.firstOrNull { it.service in services }

    fun match(service: UUID, characteristics: Collection<UUID>): BleGattProfile? =
        documented.firstOrNull { profile ->
            profile.service == service && profile.notify in characteristics && profile.write in characteristics
        }

    fun maxWriteBytes(mtu: Int?): Int =
        ((mtu ?: 23).coerceAtLeast(23) - 3).coerceAtMost(MAX_WRITE_BYTES)

    fun chunk(bytes: ByteArray, maxWriteBytes: Int = DEFAULT_WRITE_BYTES): List<ByteArray> {
        val size = maxWriteBytes.coerceIn(1, MAX_WRITE_BYTES)
        return bytes.indices.step(size).map { start ->
            bytes.copyOfRange(start, start + minOf(size, bytes.size - start))
        }
    }

    private fun profile(service: String, notify: String, write: String, label: String) =
        BleGattProfile(UUID.fromString(service), UUID.fromString(notify), UUID.fromString(write), label)
}
