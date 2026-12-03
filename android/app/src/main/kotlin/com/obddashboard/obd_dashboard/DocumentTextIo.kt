package com.obddashboard.obd_dashboard

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.InterruptedIOException
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.charset.StandardCharsets

internal class DocumentTooLargeException : IOException("JSON exceeds 2 MiB")

internal object DocumentTextIo {
    const val maxInputBytes = 2 * 1024 * 1024
    private const val bufferSize = 8192

    fun read(input: InputStream): String = input.use {
        val bytes = ByteArrayOutputStream()
        val buffer = ByteArray(bufferSize)
        while (true) {
            checkInterrupted()
            val count = input.read(buffer)
            if (count < 0) break
            if (count == 0) throw IOException("No progress reading the document")
            if (bytes.size() + count > maxInputBytes) throw DocumentTooLargeException()
            bytes.write(buffer, 0, count)
        }
        StandardCharsets.UTF_8.newDecoder()
            .decode(ByteBuffer.wrap(bytes.toByteArray())).toString()
    }

    fun write(output: OutputStream, content: String) {
        output.bufferedWriter(StandardCharsets.UTF_8).use { writer ->
            var offset = 0
            while (offset < content.length) {
                checkInterrupted()
                val count = minOf(bufferSize, content.length - offset)
                writer.write(content, offset, count)
                offset += count
            }
        }
    }

    private fun checkInterrupted() {
        if (Thread.currentThread().isInterrupted) throw InterruptedIOException()
    }
}
