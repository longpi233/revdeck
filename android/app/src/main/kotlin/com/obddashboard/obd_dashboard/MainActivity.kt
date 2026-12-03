package com.obddashboard.obd_dashboard

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.nio.charset.CharacterCodingException
import java.util.concurrent.Executors
import java.util.concurrent.Future

class MainActivity : FlutterActivity() {
    private var filesChannel: MethodChannel? = null
    private var themeChannel: MethodChannel? = null
    private val fileRequests = DocumentFileRequests<FileRequest>()
    private val fileExecutor = Executors.newSingleThreadExecutor()
    private var ioTask: Future<*>? = null
    private var nextFileRequestCode = firstFileRequestCode

    private class FileRequest(
        val result: MethodChannel.Result,
        val content: String? = null,
    )

    companion object {
        private const val firstFileRequestCode = 4201
        private const val lastFileRequestCode = 4999
        private const val fileRequestCodeKey = "obd_dashboard.nextFileRequestCode"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        nextFileRequestCode = savedInstanceState?.getInt(
            fileRequestCodeKey, firstFileRequestCode
        ) ?: firstFileRequestCode
        super.onCreate(savedInstanceState)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(fileRequestCodeKey, nextFileRequestCode)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (!flutterEngine.plugins.has(TransportPlugin::class.java)) {
            flutterEngine.plugins.add(TransportPlugin())
        }

        filesChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "obd_dashboard/files")
            .apply {
                setMethodCallHandler { call, result ->
                    when (call.method) {
                        "pickTextFile" -> {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain", "text/*"))
                            }
                            launchFilePicker(intent, FileRequest(result))
                        }
                        "saveTextFile" -> {
                            val args = call.arguments as? Map<*, *>
                            val name = args?.get("suggestedName") as? String
                            val mimeType = args?.get("mimeType") as? String
                            val content = args?.get("content") as? String
                            if (name.isNullOrBlank() || mimeType.isNullOrBlank() || content == null) {
                                result.error("INVALID_FILE_ARGUMENTS", "Name, MIME type and content are required", null)
                            } else {
                                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = mimeType
                                    putExtra(Intent.EXTRA_TITLE, name)
                                }
                                launchFilePicker(intent, FileRequest(result, content))
                            }
                        }
                        else -> result.notImplemented()
                    }
                }
            }

        themeChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "obd_dashboard/theme")
            .apply {
                setMethodCallHandler { call, result ->
                    when (call.method) {
                        "getDynamicSeedColor" -> {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                result.success(getColor(android.R.color.system_accent1_500))
                            } else {
                                result.success(null)
                            }
                        }
                        else -> result.notImplemented()
                    }
                }
            }
    }

    private fun launchFilePicker(intent: Intent, request: FileRequest) {
        val code = nextFileRequestCode
        if (!fileRequests.start(code, request)) {
            request.result.error("FILE_PICKER_BUSY", "A file request is already in progress", null)
            return
        }
        nextFileRequestCode = if (code == lastFileRequestCode) firstFileRequestCode else code + 1
        try {
            startActivityForResult(intent, code)
        } catch (_: ActivityNotFoundException) {
            complete(request) { it.notImplemented() }
        } catch (error: Exception) {
            complete(request) { it.error("FILE_PICKER_FAILED", error.message, null) }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val request = fileRequests.acceptResult(requestCode) ?: return
        val uri = data?.data
        when {
            resultCode == Activity.RESULT_CANCELED -> complete(request) { it.success(null) }
            resultCode != Activity.RESULT_OK || uri == null ->
                complete(request) { it.error("FILE_PICKER_FAILED", "The picker returned no document", null) }
            else -> ioTask = fileExecutor.submit { transferDocument(uri, request) }
        }
    }

    private fun transferDocument(uri: Uri, request: FileRequest) {
        val content = request.content
        val reply: (MethodChannel.Result) -> Unit = try {
            val value: Any = if (content == null) {
                val input = contentResolver.openInputStream(uri)
                    ?: throw IOException("Unable to open selected file")
                DocumentTextIo.read(input)
            } else {
                val output = contentResolver.openOutputStream(uri, "wt")
                    ?: throw IOException("Unable to open destination")
                DocumentTextIo.write(output, content)
                true
            }
            val success: (MethodChannel.Result) -> Unit = { it.success(value) }
            success
        } catch (error: Exception) {
            val code = when {
                error is DocumentTooLargeException -> "FILE_TOO_LARGE"
                error is CharacterCodingException -> "INVALID_UTF8"
                content == null -> "FILE_READ_FAILED"
                else -> "FILE_WRITE_FAILED"
            }
            val message = if (code == "INVALID_UTF8") "The selected file is not valid UTF-8" else error.message
            val failure: (MethodChannel.Result) -> Unit = { it.error(code, message, null) }
            failure
        }
        runOnUiThread { complete(request, reply) }
    }

    private fun complete(request: FileRequest, reply: (MethodChannel.Result) -> Unit) {
        if (!fileRequests.finish(request)) return
        ioTask = null
        reply(request.result)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        filesChannel?.setMethodCallHandler(null)
        filesChannel = null
        themeChannel?.setMethodCallHandler(null)
        themeChannel = null
        ioTask?.cancel(true)
        ioTask = null
        fileRequests.cancel()?.result?.error("FILE_PICKER_CANCELLED", "The activity detached", null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        super.onDestroy()
        fileExecutor.shutdownNow()
    }
}
