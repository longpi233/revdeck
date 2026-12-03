package com.obddashboard.obd_dashboard

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.nio.charset.CharacterCodingException
import org.junit.Assert.*
import org.junit.Test

class DocumentTextIoTest {
    @Test
    fun enforcesInputBudgetInUtf8Bytes() {
        val exact = "中".repeat(DocumentTextIo.maxInputBytes / 3) + "ab"
        assertEquals(DocumentTextIo.maxInputBytes, exact.toByteArray(Charsets.UTF_8).size)
        assertEquals(exact, DocumentTextIo.read(exact.byteInputStream(Charsets.UTF_8)))
        assertThrows(DocumentTooLargeException::class.java) {
            DocumentTextIo.read((exact + "c").byteInputStream(Charsets.UTF_8))
        }
        assertThrows(CharacterCodingException::class.java) {
            DocumentTextIo.read(byteArrayOf(0xC3.toByte(), 0x28).inputStream())
        }
    }

    @Test
    fun writesMultiMegabyteUtf8WithSurrogateAcrossChunks() {
        val text = "x".repeat(8191) + "🚗" + "中文,\r\n".repeat(400_000)
        val output = ByteArrayOutputStream()
        DocumentTextIo.write(output, text)
        assertTrue(output.size() > DocumentTextIo.maxInputBytes)
        assertEquals(text, output.toString(Charsets.UTF_8.name()))
    }

    @Test
    fun propagatesProviderIoAndCloseFailures() {
        val input = object : InputStream() {
            override fun read(): Int = throw IOException("read failed")
        }
        val output = object : OutputStream() {
            override fun write(value: Int) {}
            override fun close() = throw IOException("close failed")
        }
        assertEquals("read failed", assertThrows(IOException::class.java) {
            DocumentTextIo.read(input)
        }.message)
        assertEquals("close failed", assertThrows(IOException::class.java) {
            DocumentTextIo.write(output, "drive log")
        }.message)
    }
}
