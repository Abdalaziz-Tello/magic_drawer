package com.example.magic_sketch

import android.content.Context
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val handler = MagnetometerStreamHandler(sensorManager)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, "magic_sketch/magnetometer/events")
            .setStreamHandler(handler)

        MethodChannel(messenger, "magic_sketch/magnetometer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> result.success(
                        mapOf(
                            "label" to handler.label,
                            "maxRange" to (handler.sensor?.maximumRange?.toDouble() ?: 0.0),
                        )
                    )
                    else -> result.notImplemented()
                }
            }
    }
}
