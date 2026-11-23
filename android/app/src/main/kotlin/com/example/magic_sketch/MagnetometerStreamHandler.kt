package com.example.magic_sketch

import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Streams raw magnetometer readings as `[x, y, z, timestampNanos]` (µT).
 *
 * Prefers TYPE_MAGNETIC_FIELD_UNCALIBRATED: the calibrated sensor keeps
 * re-estimating hard-iron offset and would gradually cancel a nearby magnet.
 */
class MagnetometerStreamHandler(private val sensorManager: SensorManager) :
    EventChannel.StreamHandler, SensorEventListener {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null

    val sensor: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD_UNCALIBRATED)
            ?: sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    val label: String
        get() = when (sensor?.type) {
            Sensor.TYPE_MAGNETIC_FIELD_UNCALIBRATED -> "android-uncalibrated"
            Sensor.TYPE_MAGNETIC_FIELD -> "android-calibrated"
            else -> "android-none"
        }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        val s = sensor
        if (s == null) {
            events.error("NO_SENSOR", "No magnetometer on this device", null)
            return
        }
        sensorManager.registerListener(this, s, SensorManager.SENSOR_DELAY_FASTEST)
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val payload = doubleArrayOf(
            event.values[0].toDouble(),
            event.values[1].toDouble(),
            event.values[2].toDouble(),
            event.timestamp.toDouble(),
        )
        mainHandler.post { sink?.success(payload) }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
