package com.example.fama_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.fama/map_config"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasGoogleMapsKey" -> {
                    val key = resources.getString(R.string.google_maps_api_key).trim()
                    val configured = key.isNotEmpty() &&
                        !key.startsWith("YOUR_") &&
                        key != "ADD_GOOGLE_MAPS_API_KEY"
                    result.success(configured)
                }
                else -> result.notImplemented()
            }
        }
    }
}
