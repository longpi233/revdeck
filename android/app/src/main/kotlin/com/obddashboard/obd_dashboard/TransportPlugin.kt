package com.obddashboard.obd_dashboard

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.Closeable
import java.io.IOException
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** Engine-owned adapter session. State and sinks live on main. The reader
 * runs separately from the writer, and completions are scoped to a session ID. */
class TransportPlugin : FlutterPlugin {
    private val main = Handler(Looper.getMainLooper())
    private lateinit var writer: ExecutorService
    private lateinit var context: Context
    private lateinit var methods: MethodChannel
    private lateinit var bytes: EventChannel
    private lateinit var events: EventChannel
    private var bytesSink: EventChannel.EventSink? = null
    private var eventsSink: EventChannel.EventSink? = null
    private var active: Session? = null
    private var bleScan: BleGattScan? = null
    private var bleDevices = emptyMap<String, BluetoothDevice>()
    private var attached = false
    private val detachRegistration = ReceiverRegistration()
    private val sppUuid = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    private val usbPermissions = mutableMapOf<String, UsbPermissionRequest>()
    private val usbDetachReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != UsbManager.ACTION_USB_DEVICE_DETACHED) return
            val address = intent.usbDevice()?.deviceName ?: return
            usbPermissions[address]?.complete(false)
            active?.takeIf { it.usbAddress == address }?.let {
                finish(it, "USB_DETACHED", "USB adapter was unplugged")
            }
        }
    }

    private class Session(
        val id: String,
        val transport: Closeable,
        val usbAddress: String?,
        var opening: MethodChannel.Result?,
    ) {
        val queuedChunks = AtomicInteger(0)
        var connected = false
        var timeout: Runnable? = null
        @Volatile var closed = false
    }

    private interface AdapterTransport : Closeable {
        fun open()
        fun read(buffer: ByteArray): Int
        fun write(bytes: ByteArray)
    }

    private class SppTransport(private val socket: BluetoothSocket) : AdapterTransport {
        @SuppressLint("MissingPermission")
        override fun open() = socket.connect()
        override fun read(buffer: ByteArray) = socket.inputStream.read(buffer)
        override fun write(bytes: ByteArray) {
            socket.outputStream.write(bytes)
            socket.outputStream.flush()
        }
        override fun close() {
            try { socket.close() } catch (_: IOException) { /* Already closed. */ }
        }
    }

    private class UsbTransport(
        private val manager: UsbManager,
        private val device: UsbDevice,
        private val baudRate: Int,
        private val writer: ExecutorService,
    ) : AdapterTransport {
        private val port = UsbSerialPort()
        override fun open() = port.open(manager, device, baudRate)
        override fun read(buffer: ByteArray) = port.read(buffer, 250)
        override fun write(bytes: ByteArray) = port.write(bytes, 1000)
        override fun close() {
            port.cancel()
            // Don't wait for the kernel on main. The writer releases this port
            // before it opens another, and finishes cleanup on engine detach.
            writer.execute { port.close() }
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        writer = Executors.newSingleThreadExecutor { Thread(it, "obd-write-connect") }
        detachRegistration.register {
            registerReceiver(usbDetachReceiver, UsbManager.ACTION_USB_DEVICE_DETACHED)
        }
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
        if (!attached) return
        attached = false
        bleScan?.cancel()
        bleDevices = emptyMap()
        detachRegistration.unregister { context.unregisterReceiver(usbDetachReceiver) }
        usbPermissions.values.toList().forEach { it.complete(false) }
        active?.let { finish(it, "DETACHED", "Flutter engine detached") }
        methods.setMethodCallHandler(null)
        bytes.setStreamHandler(null)
        events.setStreamHandler(null)
        bytesSink = null
        eventsSink = null
        writer.shutdown()
    }

    @SuppressLint("MissingPermission")
    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getAndroidSdkInt" -> result.success(Build.VERSION.SDK_INT)
                "discoverDevices" -> {
                    val devices = when (call.argument<String>("type")) {
                        "bluetoothSpp" -> adapter().bondedDevices.map {
                            mapOf("id" to it.address, "name" to (it.name ?: it.address),
                                  "type" to "bluetoothSpp", "address" to it.address)
                        }
                        "usbSerial" -> discoverUsbDevices()
                        "bleGatt" -> {
                            discoverBleDevices(call.argument<String>("scanId"), result)
                            return
                        }
                        else -> throw IllegalArgumentException("Transport is not implemented")
                    }
                    result.success(devices)
                }
                "cancelBleGattScan" -> {
                    val id = requireNotNull(call.argument<String>("scanId"))
                    bleScan?.takeIf { it.id == id }?.cancel()
                    result.success(null)
                }
                "requestUsbPermission" -> {
                    requestUsbPermission(requireNotNull(call.argument<String>("address")), result)
                }
                "connect" -> connect(call, result)
                "write" -> {
                    val session = requireSession(call)
                    val payload = requireNotNull(call.argument<ByteArray>("bytes"))
                    check(session.connected) { "Adapter is not connected" }
                    when (val transport = session.transport) {
                        is BleGattConnection -> {
                            require(payload.isNotEmpty() && payload.size <= BleGattProfiles.MAX_WRITE_BYTES) {
                                "Invalid write size"
                            }
                            transport.write(payload) { code, message ->
                                if (code == null) result.success(null)
                                else result.error(code, message, null)
                            }
                        }
                        is AdapterTransport -> {
                            require(payload.isNotEmpty() && payload.size <= 256) { "Invalid write size" }
                            writeStream(session, transport, payload, result)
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
            if (call.method == "requestUsbPermission" || call.argument<String>("type") == "usbSerial") {
                result.error("USB_PERMISSION", "USB permission is required", null)
            } else {
                result.error("BLUETOOTH_PERMISSION", "Bluetooth permission is required", null)
            }
        } catch (error: Exception) {
            result.error("TRANSPORT_ERROR", error.message, null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun connect(call: MethodCall, result: MethodChannel.Result) {
        val type = call.argument<String>("type")
        require(type == "bluetoothSpp" || type == "usbSerial" || type == "bleGatt") {
            "Transport is not implemented"
        }
        if (active != null) {
            result.error("BUSY", "Disconnect the current adapter first", null)
            return
        }
        val id = requireNotNull(call.argument<String>("sessionId"))
        val address = requireNotNull(call.argument<String>("address"))
        if (type == "bleGatt") {
            connectBle(id, address, result)
            return
        }
        val usb = type == "usbSerial"
        val transport = if (usb) {
            val baudRate = call.argument<Int>("baudRate") ?: 38400
            require(isSupportedUsbBaudRate(baudRate)) { "Unsupported USB baud rate" }
            val manager = usbManager() ?: throw IllegalStateException("USB host is unavailable")
            val device = findUsbDevice(manager, address)
                ?: throw IllegalArgumentException("USB serial adapter is not attached")
            if (!manager.hasPermission(device)) {
                result.error("USB_PERMISSION", "USB permission is required", null)
                return
            }
            UsbTransport(manager, device, baudRate, writer)
        } else {
            // Paired devices only.
            val device = adapter().bondedDevices.firstOrNull { it.address == address }
                ?: throw IllegalArgumentException("Adapter must be paired in Android settings")
            SppTransport(device.createRfcommSocketToServiceRecord(sppUuid))
        }
        val session = Session(id, transport, address.takeIf { usb }, result)
        begin(session, if (usb) "USB serial" else "Bluetooth")
        writer.execute {
            if (session.closed) return@execute
            try {
                transport.open()
                main.post {
                    if (active !== session) return@post
                    connected(session)
                    read(session, transport)
                }
            } catch (error: Exception) {
                val code = if (usb && error is SecurityException) "USB_PERMISSION" else "CONNECT_FAILED"
                main.post { finish(session, code, error.message) }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun discoverBleDevices(id: String?, result: MethodChannel.Result) {
        val adapter = adapter()
        val scanner = adapter.bluetoothLeScanner ?: throw IllegalStateException("Bluetooth LE scanning is unavailable")
        val bonded = adapter.bondedDevices
        bleScan?.cancel()
        val scan = BleGattScan(id, scanner, main) { devices, code, message ->
            bleScan = null
            if (code == null) {
                // Keep Android's scanned device object, including its LE address type.
                bleDevices = devices.associate { it.address to it.device }
                result.success(devices.map { it.toMap() })
            } else result.error(code, message, null)
        }
        bleScan = scan
        scan.start(bonded)
    }

    @SuppressLint("MissingPermission")
    private fun connectBle(id: String, address: String, result: MethodChannel.Result) {
        val adapter = adapter()
        val device = bleDevices[address] ?: adapter.getRemoteDevice(address)
        bleScan?.cancel()
        lateinit var session: Session
        val transport = BleGattConnection(
            main,
            onSubscribed = { clearTimeout(session) },
            onReady = { if (active === session) connected(session) },
            onFailure = { code, message -> finish(session, code, message) },
            onBytes = { chunk -> deliver(session, chunk) },
        )
        session = Session(id, transport, null, result)
        begin(session, "Bluetooth LE")
        transport.open(context, device)
    }

    private fun begin(session: Session, label: String) {
        active = session
        val timeout = Runnable { finish(session, "CONNECT_TIMEOUT", "$label connect timed out") }
        session.timeout = timeout
        main.postDelayed(timeout, 10_000)
    }

    private fun connected(session: Session) {
        clearTimeout(session)
        session.connected = true
        session.opening?.success(null)
        session.opening = null
        emit(session, "connected", null)
    }

    private fun writeStream(
        session: Session, transport: AdapterTransport, payload: ByteArray, result: MethodChannel.Result,
    ) {
        writer.execute {
            if (session.closed) {
                main.post { result.error("CANCELLED", "Session was closed", null) }
                return@execute
            }
            try {
                transport.write(payload)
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

    private fun usbManager() = context.getSystemService(Context.USB_SERVICE) as? UsbManager

    private fun findUsbDevice(manager: UsbManager, address: String) =
        manager.deviceList[address]?.takeIf { isSupportedObdUsbDevice(it) }

    private fun discoverUsbDevices(): List<Map<String, Any>> {
        val manager = usbManager() ?: return emptyList()
        return manager.deviceList.values.sortedBy { it.deviceName }.mapNotNull { device ->
            val family = identifyChipFamily(device) ?: return@mapNotNull null
            mapOf(
                "id" to device.deviceName,
                "name" to (device.productName?.takeIf { it.isNotBlank() } ?: family),
                "type" to "usbSerial",
                "address" to device.deviceName,
                "vendorId" to device.vendorId,
                "productId" to device.productId,
                "chipFamily" to family,
                "hasPermission" to manager.hasPermission(device),
            )
        }
    }

    private fun requestUsbPermission(address: String, result: MethodChannel.Result) {
        val manager = usbManager()
        val device = manager?.let { findUsbDevice(it, address) }
        if (manager == null || device == null) {
            result.success(false)
        } else if (manager.hasPermission(device)) {
            result.success(true)
        } else {
            val existing = usbPermissions[address]
            if (existing != null) {
                existing.results.add(result)
                return
            }
            val request = UsbPermissionRequest(manager, device, result)
            usbPermissions[address] = request
            request.start()
        }
    }

    private inner class UsbPermissionRequest(
        private val manager: UsbManager,
        private val device: UsbDevice,
        result: MethodChannel.Result,
    ) {
        val results = mutableListOf(result)
        private val address = device.deviceName
        private val action = "${context.packageName}.USB_PERMISSION.${UUID.randomUUID()}"
        private var pendingIntent: PendingIntent? = null
        private val registration = ReceiverRegistration()
        private val timeout = Runnable { complete(false) }
        private val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action != action || intent.usbDevice()?.deviceName != address) return
                val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                complete(granted && manager.hasPermission(device))
            }
        }

        fun start() {
            try {
                registration.register { registerReceiver(receiver, action) }
                val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
                val intent = Intent(action).setPackage(context.packageName)
                val callback = PendingIntent.getBroadcast(
                    context, 0, intent, PendingIntent.FLAG_ONE_SHOT or mutable,
                )
                pendingIntent = callback
                main.postDelayed(timeout, 15_000)
                manager.requestPermission(device, callback)
            } catch (_: Exception) {
                complete(false)
            }
        }

        fun complete(granted: Boolean) {
            if (usbPermissions[address] !== this) return
            usbPermissions.remove(address)
            main.removeCallbacks(timeout)
            registration.unregister { context.unregisterReceiver(receiver) }
            pendingIntent?.cancel()
            results.forEach { it.success(granted) }
        }
    }

    @SuppressLint("UnspecifiedRegisterReceiverFlag")
    private fun registerReceiver(receiver: BroadcastReceiver, action: String) {
        val filter = IntentFilter(action)
        if (Build.VERSION.SDK_INT >= 33) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
    }

    @Suppress("DEPRECATION")
    private fun Intent.usbDevice(): UsbDevice? =
        if (Build.VERSION.SDK_INT >= 33) {
            getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
        } else {
            getParcelableExtra(UsbManager.EXTRA_DEVICE)
        }

    @SuppressLint("MissingPermission")
    private fun adapter() = (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)
        ?.adapter?.also { check(it.isEnabled) { "Bluetooth is off" } }
        ?: throw IllegalStateException("Bluetooth is unavailable")

    private fun requireSession(call: MethodCall): Session = active
        ?.takeIf { it.id == call.argument<String>("sessionId") }
        ?: throw IllegalStateException("No matching adapter session")

    private fun read(session: Session, transport: AdapterTransport) {
        Thread({
            val buffer = ByteArray(512)
            var message: String? = "Adapter stream ended"
            try {
                while (!session.closed) {
                    val count = transport.read(buffer)
                    if (count < 0) break
                    if (count == 0) continue
                    if (session.queuedChunks.incrementAndGet() > 32) {
                        session.queuedChunks.decrementAndGet()
                        throw IOException("Adapter input exceeded budget")
                    }
                    val chunk = buffer.copyOf(count)
                    main.post {
                        session.queuedChunks.decrementAndGet()
                        deliver(session, chunk)
                    }
                }
            } catch (error: Exception) { message = error.message }
            finally {
                main.post { finish(session, "DISCONNECTED", message) }
            }
        }, "obd-read-${session.id}").apply { isDaemon = true }.start()
    }

    private fun deliver(session: Session, chunk: ByteArray) {
        if (active === session) bytesSink?.success(mapOf("sessionId" to session.id, "bytes" to chunk))
    }

    private fun finish(session: Session, code: String, message: String?) {
        if (active !== session) return
        active = null
        session.closed = true
        clearTimeout(session)
        val transport = session.transport
        if (transport is BleGattConnection) transport.close(code, message)
        else transport.close()
        session.opening?.error(code, message, null)
        session.opening = null
        emit(session, "disconnected", message)
    }

    private fun clearTimeout(session: Session) {
        session.timeout?.let { main.removeCallbacks(it) }
        session.timeout = null
    }

    private fun emit(session: Session, kind: String, message: String?) {
        eventsSink?.success(mapOf("sessionId" to session.id, "kind" to kind, "message" to message))
    }

}

/** Tracks dynamic registration so timeout, detach and failure can share cleanup. */
internal class ReceiverRegistration {
    private var registered = false

    fun register(action: () -> Unit) {
        if (registered) return
        action()
        registered = true
    }

    fun unregister(action: () -> Unit) {
        if (!registered) return
        registered = false
        try {
            action()
        } catch (_: IllegalArgumentException) {
            // The platform may already have removed the receiver.
        }
    }
}
