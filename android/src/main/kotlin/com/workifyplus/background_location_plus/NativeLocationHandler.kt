package com.workifyplus.background_location_plus

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import com.google.android.gms.location.Priority

class NativeLocationHandler(
    private val context: Context,
) : MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private var events: EventChannel.EventSink? = null
    private var activity: Activity? = null
    private var permissionResult: MethodChannel.Result? = null

    companion object {
        private const val REQUEST_LOCATION = 9001
        private const val REQUEST_BACKGROUND_LOCATION = 9002
    }

    fun setActivity(activity: Activity?) {
        this.activity = activity
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {

            "configure" -> {
                val interval = call.argument<Int>("timeInterval") ?: 10000
                val distance = call.argument<Double>("distanceFilter")?.toFloat() ?: 0f
                val accuracyStr = call.argument<String>("accuracy") ?: "balanced"
                val notifTitle = call.argument<String>("notificationTitle")
                val notifText = call.argument<String>("notificationText")

                val priority = when (accuracyStr) {
                    "best" -> Priority.PRIORITY_HIGH_ACCURACY
                    "balanced" -> Priority.PRIORITY_BALANCED_POWER_ACCURACY
                    "low" -> Priority.PRIORITY_LOW_POWER
                    else -> Priority.PRIORITY_BALANCED_POWER_ACCURACY
                }

                ForegroundLocationService.applyConfig(interval, distance, priority)

                if (notifTitle != null) {
                    ForegroundLocationService.notificationTitle = notifTitle
                }
                if (notifText != null) {
                    ForegroundLocationService.notificationText = notifText
                }

                if (ForegroundLocationService.isRunning()) {
                    ForegroundLocationService.requestConfigReload()
                }

                result.success(true)
            }

            "initialize" -> {
                result.success(null)
            }

            "start" -> {
                if (!hasLocationPermission()) {
                    result.success(false)
                    return
                }
                try {
                    startForegroundService()
                    result.success(true)
                } catch (e: Exception) {
                    result.error("START_FAILED", e.message, null)
                }
            }

            "stop" -> {
                stopForegroundService()
                result.success(true)
            }

            "isRunning" -> {
                result.success(ForegroundLocationService.isRunning())
            }

            "requestPermissions" -> {
                val act = activity
                if (act == null) {
                    result.success(false)
                    return
                }

                if (hasLocationPermission()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !hasBackgroundPermission()) {
                        permissionResult = result
                        ActivityCompat.requestPermissions(
                            act,
                            arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
                            REQUEST_BACKGROUND_LOCATION
                        )
                    } else {
                        result.success(true)
                    }
                } else {
                    permissionResult = result
                    ActivityCompat.requestPermissions(
                        act,
                        arrayOf(
                            Manifest.permission.ACCESS_FINE_LOCATION,
                            Manifest.permission.ACCESS_COARSE_LOCATION,
                        ),
                        REQUEST_LOCATION
                    )
                }
            }

            "openAppSettings" -> {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                intent.data = Uri.parse("package:${context.packageName}")
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    // MARK: - Permission result callback

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        when (requestCode) {
            REQUEST_LOCATION -> {
                val granted = grantResults.isNotEmpty() &&
                        grantResults[0] == PackageManager.PERMISSION_GRANTED

                if (granted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !hasBackgroundPermission()) {
                    val act = activity
                    if (act != null) {
                        ActivityCompat.requestPermissions(
                            act,
                            arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
                            REQUEST_BACKGROUND_LOCATION
                        )
                        return true
                    }
                }

                permissionResult?.success(granted)
                permissionResult = null
                return true
            }
            REQUEST_BACKGROUND_LOCATION -> {
                val granted = grantResults.isNotEmpty() &&
                        grantResults[0] == PackageManager.PERMISSION_GRANTED
                permissionResult?.success(granted || hasLocationPermission())
                permissionResult = null
                return true
            }
        }
        return false
    }

    private fun hasLocationPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasBackgroundPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                context, Manifest.permission.ACCESS_BACKGROUND_LOCATION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    // MARK: - Foreground Service controls

    private fun startForegroundService() {
        val intent = Intent(context, ForegroundLocationService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }

    private fun stopForegroundService() {
        val intent = Intent(context, ForegroundLocationService::class.java)
        context.stopService(intent)
    }

    // MARK: - Event Channel handlers

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        this.events = events
        ForegroundLocationService.setEventSink(events)
    }

    override fun onCancel(arguments: Any?) {
        this.events = null
        ForegroundLocationService.setEventSink(null)
    }
}
