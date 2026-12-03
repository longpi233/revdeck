package com.obddashboard.obd_dashboard

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.UUID

class BleGattProfilesTest {
    @Test
    fun matchesFff0() = assertProfile(
        "FFF0",
        "0000fff0-0000-1000-8000-00805f9b34fb",
        "0000fff1-0000-1000-8000-00805f9b34fb",
        "0000fff2-0000-1000-8000-00805f9b34fb",
    )

    @Test
    fun matchesFfe0() = assertProfile(
        "FFE0",
        "0000ffe0-0000-1000-8000-00805f9b34fb",
        "0000ffe1-0000-1000-8000-00805f9b34fb",
        "0000ffe1-0000-1000-8000-00805f9b34fb",
    )

    @Test
    fun matchesIsscMicrochip() = assertProfile(
        "ISSC/Microchip",
        "e7810a71-73ae-499d-8c15-faa9aef0c3f2",
        "bef8d6c9-9c21-4c9e-b632-bd58c1009f9f",
        "bef8d6c9-9c21-4c9e-b632-bd58c1009f9f",
    )

    @Test
    fun matchesNordicUart() = assertProfile(
        "Nordic UART",
        "6e400001-b5a3-f393-e0a9-e50e24dcca9e",
        "6e400003-b5a3-f393-e0a9-e50e24dcca9e",
        "6e400002-b5a3-f393-e0a9-e50e24dcca9e",
    )

    @Test
    fun rejectsUnsupportedServicesEvenWithKnownCharacteristics() {
        val unknown = UUID.fromString("000018f0-0000-1000-8000-00805f9b34fb")
        val known = BleGattProfiles.documented.first()
        assertNull(BleGattProfiles.advertised(listOf(unknown)))
        assertNull(BleGattProfiles.match(unknown, setOf(known.notify, known.write)))
    }

    @Test
    fun rejectsMissingOrCrossServiceCharacteristics() {
        val split = BleGattProfiles.documented.first()
        val other = BleGattProfiles.documented.last()
        val services = mapOf(split.service to setOf(split.notify), other.service to setOf(split.write))
        assertEquals(split, BleGattProfiles.advertised(services.keys))
        for ((service, characteristics) in services) {
            assertNull(BleGattProfiles.match(service, characteristics))
        }
    }

    @Test
    fun limitsWritesByAttPayloadAndMaximumAttributeSize() {
        assertEquals(20, BleGattProfiles.maxWriteBytes(null))
        assertEquals(20, BleGattProfiles.maxWriteBytes(0))
        assertEquals(20, BleGattProfiles.maxWriteBytes(23))
        assertEquals(244, BleGattProfiles.maxWriteBytes(247))
        assertEquals(512, BleGattProfiles.maxWriteBytes(517))
    }

    @Test
    fun splitsDefaultWritesWithoutLosingBytesOrCreatingEmptyChunks() {
        val bytes = ByteArray(41) { it.toByte() }
        assertTrue(BleGattProfiles.chunk(byteArrayOf()).isEmpty())
        assertEquals(listOf(20, 20), BleGattProfiles.chunk(bytes.copyOf(40)).map { it.size })
        val chunks = BleGattProfiles.chunk(bytes)
        assertEquals(listOf(20, 20, 1), chunks.map { it.size })
        assertArrayEquals(bytes, chunks.reduce { all, chunk -> all + chunk })
    }

    @Test
    fun chunksAtNegotiatedAndBoundedSizes() {
        val bytes = ByteArray(1025) { it.toByte() }
        assertEquals(listOf(244, 244, 244, 244, 49), BleGattProfiles.chunk(bytes, 244).map { it.size })
        val chunks = BleGattProfiles.chunk(bytes, 1024)
        assertEquals(listOf(512, 512, 1), chunks.map { it.size })
        assertArrayEquals(bytes, chunks.reduce { all, chunk -> all + chunk })
    }

    private fun assertProfile(label: String, service: String, notify: String, write: String) {
        val expected = BleGattProfile(UUID.fromString(service), UUID.fromString(notify), UUID.fromString(write), label)
        val advertised = BleGattProfiles.advertised(listOf(expected.service))
        assertEquals(expected, advertised)
        assertEquals(expected, BleGattProfiles.match(expected.service, setOf(expected.notify, expected.write)))
    }
}
