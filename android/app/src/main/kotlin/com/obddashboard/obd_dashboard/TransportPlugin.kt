package com.obddashboard.obd_dashboard

import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** Engine-owned SPP session. State/sinks live on main; blocking reads never
 * occupy the writer. Every completion is scoped to its socket/session ID. */
class TransportPlugin : FlutterPlugin {
    private val main = Handler(Looper.getMainLooper())
    private val writer = Executors.newSingleThreadExecutor { Thread(it, "obd-write-connect") }
    private lateinit var context: Context
    private lateinit var methods: MethodChannel
    private lateinit var bytes: EventChannel
    private lateinit var events: EventChannel
    private var bytesSink: EventChannel.EventSink? = null
    private var eventsSink: EventChannel.EventSink? = null
    private var active: Session? = null
    private var attached = false
    private val sppUuid = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")

    private class Session(val id: String, val socket: BluetoothSocket,
                          var opening: MethodChannel.Result?) {
        val queuedChunks = AtomicInteger(0)
        var connected = false
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        attached = true
        methods = MethodChannel(binding.binaryMessenger, "obd_dashboard/transport")
        bytes = EventChannel(binding.binaryMessenger, "obd_dashboard/transport/bytes")
        events = EventChannel(binding.binaryMessenger, "obd_dashboard/transport/events")
        methods.setMethodCallHandler(::handle)
        bytes.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) { bytesSink = sink }
            override fun onCancel(arguments: Any?) { bytesSink = null }
        })
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) { eventsSink = sink }
            override fun onCancel(arguments: Any?) { eventsSink = null }
        })
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        active?.let { finish(it, "DETACHED", "Flutter engine detached") }
        attached = false
        methods.setMethodCallHandler(null)
        bytes.setStreamHandler(null)
        events.setStreamHandler(null)
        bytesSink = null
        eventsSink = null
        writer.shutdownNow()
    }

    @SuppressLint("MissingPermission")
    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "discoverDevices" -> {
                    requireSpp(call)
                    val devices = adapter().bondedDevices.map {
                        mapOf("id" to it.address, "name" to (it.name ?: it.address),
                              "type" to "bluetoothSpp", "address" to it.address)
                    }
                    result.success(devices)
                }
                "connect" -> {
                    requireSpp(call)
                    if (active != null) {
                        result.error("BUSY", "Disconnect the current adapter first", null)
                        return
                    }
                    val id = requireNotNull(call.argument<String>("sessionId"))
                    val address = requireNotNull(call.argument<String>("address"))
                    // Paired devices only. No scanning or hidden RFCOMM fallback.
                    val device = adapter().bondedDevices.firstOrNull { it.address == address }
                        ?: throw IllegalArgumentException("Adapter must be paired in Android settings")
                    val session = Session(id, device.createRfcommSocketToServiceRecord(sppUuid), result)
                    active = session // publish BEFORE blocking connect, so cancel can close it
                    main.postDelayed({
                        if (active === session && !session.connected) {
                            finish(session, "CONNECT_TIMEOUT", "Bluetooth connect timed out")
                        }
                    }, 10000)
                    writer.execute {
                        try {
                            session.socket.connect()
                            main.post {
                                if (attached && active === session) {
                                    session.connected = true
                                    session.opening?.success(null)
                                    session.opening = null
                                    emit(session, "connected", null)
                                    read(session)
                                } else close(session.socket)
                            }
                        } catch (error: Exception) {
                            main.post { finish(session, "CONNECT_FAILED", error.message) }
                        }
                    }
                }
                "write" -> {
                    val session = requireSession(call)
                    val payload = requireNotNull(call.argument<ByteArray>("bytes"))
                    require(payload.isNotEmpty() && payload.size <= 256) { "Invalid write size" }
                    check(session.connected) { "Adapter is not connected" }
                    writer.execute {
                        try {
                            session.socket.outputStream.write(payload)
                            session.socket.outputStream.flush()
                            main.post {
                                if (active === session) result.success(null)
                                else result.error("CANCELLED", "Session was closed", null)
                            }
                        } catch (error: Exception) {
                            main.post {
                                result.error("WRITE_FAILED", error.message, null)
                                finish(session, "WRITE_FAILED", error.message)
                            }
                        }
                    }
                }
                "disconnect" -> {
                    // Late cleanup from an old session must never close a new socket.
                    active?.takeIf { it.id == call.argument<String>("sessionId") }
                        ?.let { finish(it, "CANCELLED", "Disconnected") }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (error: SecurityException) {
            result.error("BLUETOOTH_PERMISSION", "Bluetooth permission is required", null)
        } catch (error: Exception) {
            result.error("TRANSPORT_ERROR", error.message, null)
        }
    }

    private fun requireSpp(call: MethodCall) {
        require(call.argument<String>("type") == "bluetoothSpp") { "Transport is not implemented" }
    }

    @SuppressLint("MissingPermission")
    private fun adapter() = (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)
        ?.adapter?.also { check(it.isEnabled) { "Bluetooth is off" } }
        ?: throw IllegalStateException("Bluetooth is unavailable")

    private fun requireSession(call: MethodCall): Session = active
        ?.takeIf { it.id == call.argument<String>("sessionId") }
        ?: throw IllegalStateException("No matching adapter session")

    private fun read(session: Session) {
        Thread({
            val buffer = ByteArray(512)
            var message: String? = "Adapter stream ended"
            try {
                while (true) {
                    val count = session.socket.inputStream.read(buffer)
                    if (count < 0) break
                    if (count == 0) continue
                    check(session.queuedChunks.incrementAndGet() <= 32) { "Adapter input exceeded budget" }
                    val chunk = buffer.copyOf(count)
                    main.post {
                        session.queuedChunks.decrementAndGet()
                        if (active === session) bytesSink?.success(
                            mapOf("sessionId" to session.id, "bytes" to chunk))
                    }
                }
            } catch (error: Exception) { message = error.message }
            finally {
                close(session.socket)
                main.post { finish(session, "DISCONNECTED", message) }
            }
        }, "obd-read-${session.id}").apply { isDaemon = true }.start()
    }

    private fun finish(session: Session, code: String, message: String?) {
        if (active !== session) return
        active = null
        // BluetoothSocket.close aborts blocking connect/read/write from another thread.
        close(session.socket)
        session.opening?.error(code, message, null)
        session.opening = null
        emit(session, "disconnected", message)
    }

    private fun emit(session: Session, kind: String, message: String?) {
        eventsSink?.success(mapOf("sessionId" to session.id, "kind" to kind, "message" to message))
    }

    private fun close(socket: BluetoothSocket) {
        try { socket.close() } catch (_: IOException) { /* Already closed. */ }
    }
}
