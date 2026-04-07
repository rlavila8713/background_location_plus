package com.workifyplus.background_location_plus

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import com.google.android.gms.location.*
import io.flutter.plugin.common.EventChannel
import com.google.android.gms.location.Priority

class ForegroundLocationService : Service() {

    companion object {
        private const val CHANNEL_ID = "bg_loc_channel"
        private const val NOTIF_ID = 888
        private var sink: EventChannel.EventSink? = null

        fun setEventSink(s: EventChannel.EventSink?) { sink = s }

        private var running = false
        fun isRunning(): Boolean = running

        var updateInterval: Long = 5000L
        var minDistance: Float = 10f
        var priority: Int = Priority.PRIORITY_HIGH_ACCURACY
        var notificationTitle: String = "Location tracking"
        var notificationText: String = "Tracking active"

        private var configReloadRequested = false
        private var serviceInstance: ForegroundLocationService? = null

        fun applyConfig(interval: Int, distance: Float, prio: Int) {
            updateInterval = interval.toLong()
            minDistance = distance
            priority = prio
        }

        fun requestConfigReload() {
            configReloadRequested = true
            serviceInstance?.reloadLocationUpdates()
        }
    }

    private lateinit var fusedClient: FusedLocationProviderClient
    private lateinit var locationCallback: LocationCallback

    override fun onCreate() {
        super.onCreate()
        serviceInstance = this
        createNotificationChannel()
        fusedClient = LocationServices.getFusedLocationProviderClient(this)

        locationCallback = object : LocationCallback() {
            override fun onLocationResult(result: LocationResult) {
                result.locations.forEach { loc ->
                    val map = hashMapOf<String, Any?>(
                        "latitude" to loc.latitude,
                        "longitude" to loc.longitude,
                        "accuracy" to loc.accuracy.toDouble(),
                        "speed" to loc.speed.toDouble(),
                        "timestamp" to loc.time
                    )
                    sink?.success(map)
                }
            }

            override fun onLocationAvailability(availability: LocationAvailability) {
                if (!availability.isLocationAvailable) {
                    sink?.error(
                        "LOCATION_UNAVAILABLE",
                        "Location services are unavailable",
                        null
                    )
                }
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        running = true
        startForeground(NOTIF_ID, buildNotification())
        startLocationUpdates()
        return START_STICKY
    }

    override fun onDestroy() {
        stopLocationUpdates()
        running = false
        serviceInstance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    fun reloadLocationUpdates() {
        if (!running) return
        configReloadRequested = false
        stopLocationUpdates()
        startLocationUpdates()
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIF_ID, buildNotification())
    }

    private fun startLocationUpdates() {
        val request = LocationRequest.Builder(updateInterval)
            .setPriority(priority)
            .setMinUpdateDistanceMeters(minDistance)
            .setMinUpdateIntervalMillis(updateInterval)
            .build()

        try {
            fusedClient.requestLocationUpdates(request, locationCallback, Looper.getMainLooper())
        } catch (sec: SecurityException) {
            sink?.error("PERMISSION_DENIED", "Missing location permission", null)
        } catch (e: Exception) {
            sink?.error("LOCATION_ERROR", e.message, null)
        }
    }

    private fun stopLocationUpdates() {
        try {
            fusedClient.removeLocationUpdates(locationCallback)
        } catch (_: Exception) { }
    }

    private fun buildNotification(): Notification {
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, openIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(notificationTitle)
            .setContentText(notificationText)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID, "Background Location", NotificationManager.IMPORTANCE_LOW
            )
            channel.setSound(null, null)
            nm.createNotificationChannel(channel)
        }
    }
}
