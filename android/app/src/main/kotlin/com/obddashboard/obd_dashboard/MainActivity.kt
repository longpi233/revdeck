package com.obddashboard.obd_dashboard

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val transportChannel = "obd_dashboard/transport"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, transportChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Hardware adapters are intentionally introduced behind this
                    // versioned boundary. Concrete BluetoothSocket and USB
                    // Serial implementations will be added without changing
                    // feature-layer APIs.
                    "discoverDevices" -> result.success(emptyList<Map<String, Any?>>())
                    "connect", "write", "disconnect" ->
                        result.notImplemented()
                    else -> result.notImplemented()
                }
            }
    }
}