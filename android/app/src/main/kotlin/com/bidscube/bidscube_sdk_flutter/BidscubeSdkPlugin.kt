package com.bidscube.bidscube_sdk_flutter

import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/**
 * Flutter ↔ Android Bidscube bridge.
 *
 * Android native ad rendering is **not implemented**. Advertised Dart APIs
 * (`getBannerAdView`, video, native, `requestAd`) return `UNIMPLEMENTED`
 * instead of placeholder success strings. Production Android apps must
 * initialize with `useFlutterOnly: true`.
 *
 * **Expected Dart callbacks (invoke from native/thread main) once a native
 * SDK is bridged:**
 * `onAdLoading`, `onAdLoaded`, `onAdDisplayed`, `onAdFailed`, `onAdClicked`,
 * `onAdClosed`, `onVideoAdStarted`, `onVideoAdCompleted`, `onVideoAdSkipped`,
 * `onUserRewarded`
 *
 * Use argument map `{ "placementId": id }` plus `errorCode`, `errorMessage`
 * for failures (`onAdFailed`), matching Dart [MethodChannelBidscube].
 */
class BidscubeSdkPlugin : FlutterPlugin, MethodCallHandler {

    companion object {
        private const val TAG = "BidscubeSdkFlutter"
        private const val UNIMPLEMENTED = "UNIMPLEMENTED"
        private const val ANDROID_NATIVE_MESSAGE =
            "Android native Bidscube bridge is not implemented. " +
                "Initialize with BidscubeSDK.initialize(..., useFlutterOnly: true)."
    }

    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "bidscube_sdk")
        channel.setMethodCallHandler(this)
        binding.platformViewRegistry.registerViewFactory(
            "bidscube_ad_view",
            BidscubeAdViewFactory(mutableMapOf()),
        )
        Log.w(TAG, ANDROID_NATIVE_MESSAGE)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> unimplemented(result, call.method)
            "getImageAdView",
            "getVideoAdView",
            "getInterstitialVideoAdView",
            "getRewardedVideoAdView",
            "getNativeAdView",
            "getBannerAdView",
            "requestAd",
            "removeAdCallback",
            "requestConsentInfoUpdate",
            "showConsentForm" -> unimplemented(result, call.method)
            "getSKAdNetworkIds" -> {
                // Flutter API is iOS-centric; Android returns an empty list.
                result.success(emptyList<String>())
            }
            else -> result.notImplemented()
        }
    }

    private fun unimplemented(result: Result, method: String) {
        Log.w(TAG, "Refusing silent stub for $method: $ANDROID_NATIVE_MESSAGE")
        result.error(UNIMPLEMENTED, "$ANDROID_NATIVE_MESSAGE (method=$method)", null)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
