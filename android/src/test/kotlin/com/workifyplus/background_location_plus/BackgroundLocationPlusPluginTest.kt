package com.workifyplus.background_location_plus

import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.Test
import org.mockito.Mockito

internal class NativeLocationHandlerTest {

    private val mockContext: Context = Mockito.mock(Context::class.java)

    @Test
    fun initialize_returnsNull() {
        val handler = NativeLocationHandler(mockContext)
        val call = MethodCall("initialize", null)
        val mockResult = Mockito.mock(MethodChannel.Result::class.java)

        handler.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).success(null)
    }

    @Test
    fun isRunning_returnsFalseByDefault() {
        val handler = NativeLocationHandler(mockContext)
        val call = MethodCall("isRunning", null)
        val mockResult = Mockito.mock(MethodChannel.Result::class.java)

        handler.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).success(false)
    }

    @Test
    fun configure_returnsTrue() {
        val handler = NativeLocationHandler(mockContext)
        val args = mapOf(
            "timeInterval" to 5000,
            "distanceFilter" to 10.0,
            "accuracy" to "best"
        )
        val call = MethodCall("configure", args)
        val mockResult = Mockito.mock(MethodChannel.Result::class.java)

        handler.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).success(true)
    }

    @Test
    fun requestPermissions_returnsFalse_whenNoActivity() {
        val handler = NativeLocationHandler(mockContext)
        val call = MethodCall("requestPermissions", null)
        val mockResult = Mockito.mock(MethodChannel.Result::class.java)

        handler.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).success(false)
    }

    @Test
    fun unknownMethod_returnsNotImplemented() {
        val handler = NativeLocationHandler(mockContext)
        val call = MethodCall("nonExistentMethod", null)
        val mockResult = Mockito.mock(MethodChannel.Result::class.java)

        handler.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).notImplemented()
    }
}
