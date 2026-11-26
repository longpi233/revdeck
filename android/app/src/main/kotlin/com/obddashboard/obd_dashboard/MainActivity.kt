package com.obddashboard.obd_dashboard

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.charset.StandardCharsets

class MainActivity : FlutterActivity() {
    private val filesChannel = "obd_dashboard/files"
    private val textFileRequestCode = 4201
    private var pendingTextFileResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Real transport IO (SPP now; USB serial and BLE later) is owned by
        // the versioned TransportPlugin boundary.
        if (!flutterEngine.plugins.has(TransportPlugin::class.java)) {
            flutterEngine.plugins.add(TransportPlugin())
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, filesChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickTextFile" -> {
                        if (pendingTextFileResult != null) {
                            result.error("FILE_PICKER_BUSY", "A file picker is already open", null)
                        } else {
                            pendingTextFileResult = result
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/json"
                                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain", "text/*"))
                            }
                            startActivityForResult(intent, textFileRequestCode)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != textFileRequestCode) return
        val result = pendingTextFileResult ?: return
        pendingTextFileResult = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return
        }
        try {
            val input = contentResolver.openInputStream(data.data!!)
                ?: throw IllegalStateException("Unable to open selected file")
            input.use {
                val limit = 2 * 1024 * 1024
                val bytes = ByteArrayOutputStream()
                val buffer = ByteArray(8192)
                var total = 0
                while (true) {
                    val read = it.read(buffer)
                    if (read < 0) break
                    total += read
                    if (total > limit) {
                        result.error("FILE_TOO_LARGE", "Dashboard JSON exceeds 2 MiB", null)
                        return
                    }
                    bytes.write(buffer, 0, read)
                }
                result.success(String(bytes.toByteArray(), StandardCharsets.UTF_8))
            }
        } catch (error: Exception) {
            result.error("FILE_READ_FAILED", error.message, null)
        }
    }
}
