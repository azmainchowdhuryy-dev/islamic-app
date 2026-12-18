package com.azmain.islamic_app

import android.app.Activity
import android.hardware.*
import android.location.LocationManager
import android.location.LocationListener
import android.location.Location
import android.os.SystemClock
import android.view.Surface
import io.flutter.plugin.common.EventChannel

class Compass(private val host: Activity): EventChannel.StreamHandler, SensorEventListener, LocationListener {
    private val gps = host.getSystemService(Activity.LOCATION_SERVICE) as LocationManager
    private var fix: Location? = null
    private var lastEvent = 0L
    private val sensors = host.getSystemService(Activity.SENSOR_SERVICE) as SensorManager
    private var output: EventChannel.EventSink? = null
    private var correction = 0f
    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        onCancel(null)
        output = sink
        startLocation()
    }
    fun onPermissionResult(granted:Boolean) {
        if(output==null)return
        if(granted) startLocation() else output?.success("permission")
    }
    private fun startLocation() {
        if (host.checkSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            output?.success("permission")
            return
        }
        if (!gps.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
            output?.success("disabled")
            return
        }
        try {
            gps.requestLocationUpdates(LocationManager.GPS_PROVIDER,2000L,0f,this)
            output?.success("waiting")
        } catch (_: SecurityException) {
            output?.success("permission")
        }
    }
    override fun onLocationChanged(location: Location) {
        val age = SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos
        if (age !in 0L..15000000000L || !location.hasAccuracy() || location.accuracy > 100f) return
        val first = fix == null
        fix = location
        correction = GeomagneticField(location.latitude.toFloat(),location.longitude.toFloat(),location.altitude.toFloat(),location.time).declination
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null || (first && !sensors.registerListener(this,sensor,100000))) {
            output?.success(listOf(null,0,location.latitude,location.longitude,location.accuracy.toDouble()))
        }
    }
    override fun onProviderDisabled(provider:String) { fix = null; sensors.unregisterListener(this); output?.success("disabled") }
    override fun onProviderEnabled(provider:String) { output?.success("waiting") }
    @Deprecated("Compatibility with older Android")
    override fun onStatusChanged(provider:String?,status:Int,extras:android.os.Bundle?) {}
    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        try { gps.removeUpdates(this) } catch (_: SecurityException) {}
        output = null
        fix = null
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    @Suppress("DEPRECATION")
    override fun onSensorChanged(event: SensorEvent) {
        val loc = fix ?: return
        val now = SystemClock.elapsedRealtimeNanos()
        if(now - lastEvent < 80000000L || now - loc.elapsedRealtimeNanos > 15000000000L) return
        lastEvent = now
        val r = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(r,event.values)
        val a = SensorManager.getOrientation(r,FloatArray(3))[0]
        val offset = when(host.windowManager.defaultDisplay.rotation) {
            Surface.ROTATION_90 -> 90
            Surface.ROTATION_180 -> 180
            Surface.ROTATION_270 -> 270
            else -> 0
        }
        output?.success(listOf((Math.toDegrees(a.toDouble()) + offset + correction + 360) % 360,event.accuracy,loc.latitude,loc.longitude,loc.accuracy.toDouble()))
    }
}
