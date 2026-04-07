package com.workifyplus.background_location_plus

import android.app.Activity
import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class BackgroundLocationPlusPlugin : FlutterPlugin, ActivityAware {
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var handler: NativeLocationHandler

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, "background_location_plus/methods")
        eventChannel = EventChannel(binding.binaryMessenger, "background_location_plus/events")

        handler = NativeLocationHandler(context)
        methodChannel.setMethodCallHandler(handler)
        eventChannel.setStreamHandler(handler)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        handler.setActivity(binding.activity)
        binding.addRequestPermissionsResultListener(handler)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        handler.setActivity(null)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        handler.setActivity(binding.activity)
        binding.addRequestPermissionsResultListener(handler)
    }

    override fun onDetachedFromActivity() {
        handler.setActivity(null)
    }
}
