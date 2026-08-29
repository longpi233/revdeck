package com.obddashboard.obd_dashboard

import android.content.Context
import android.content.SharedPreferences
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val preferencesChannel = "obd_dashboard/preferences"
    private lateinit var preferences: SharedPreferences

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        preferences = getSharedPreferences("obd_dashboard", Context.MODE_PRIVATE)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, preferencesChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getString" -> {
                        val key = call.argument<String>("key")
                        if (key == null) {
                            result.error("invalid_argument", "key is required", null)
                        } else {
                            result.success(preferences.getString(key, null))
                        }
                    }

                    "setString" -> {
                        val key = call.argument<String>("key")
                        val value = call.argument<String>("value")
                        if (key == null || value == null) {
                            result.error("invalid_argument", "key and value are required", null)
                        } else {
                            val committed = preferences.edit().putString(key, value).commit()
                            if (committed) {
                                result.success(null)
                            } else {
                                result.error("write_failed", "Unable to persist preference", null)
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
