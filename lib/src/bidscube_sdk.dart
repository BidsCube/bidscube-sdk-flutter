import 'package:flutter/widgets.dart';
import 'core/sdk_config.dart';
import 'core/callbacks.dart';
import 'core/ad_position.dart';
import 'core/ad_type.dart';
import 'core/logger.dart';
import 'core/sdk_exceptions.dart';
import 'core/video_ui_policy.dart';
import 'platform/bidscube_platform.dart';
import 'platform/method_channel_bidscube.dart';
import 'platform/flutter_only_bidscube.dart';

/// Main BidsCube SDK class for Flutter
class BidscubeSDK {
  static BidscubePlatform _platform = MethodChannelBidscube();
  static BidscubePlatform? _debugPlatformOverride;
  static bool _isInitialized = false;
  static SDKConfig? _config;
  static bool _useFlutterOnly = false;
  static VideoFullscreenPolicy _videoFullscreenPolicy =
      VideoFullscreenPolicy.auto;

  /// Current video fullscreen policy. Default [VideoFullscreenPolicy.auto]:
  /// Android TV / Apple TV always fullscreen; phone fullscreen for
  /// [AdPosition.fullScreen] and [AdPosition.unknown].
  static VideoFullscreenPolicy get videoFullscreenPolicy =>
      _videoFullscreenPolicy;

  /// Override fullscreen behavior for video ads (phone and TV).
  static void setVideoFullscreenPolicy(VideoFullscreenPolicy policy) {
    _videoFullscreenPolicy = policy;
  }

  /// Inject a platform backend. For unit tests only.
  ///
  /// When set, [initialize] uses this instance instead of constructing
  /// [FlutterOnlyBidscube] or [MethodChannelBidscube].
  @visibleForTesting
  static void debugSetPlatform(BidscubePlatform platform) {
    _debugPlatformOverride = platform;
    _platform = platform;
  }

  /// Reset static SDK state. For unit tests only.
  @visibleForTesting
  static void debugReset() {
    _platform.cleanup();
    _debugPlatformOverride = null;
    _platform = MethodChannelBidscube();
    _isInitialized = false;
    _config = null;
    _useFlutterOnly = false;
    _videoFullscreenPolicy = VideoFullscreenPolicy.auto;
  }

  /// Initialize the BidsCube SDK
  ///
  /// [config] - SDK configuration object
  /// [useFlutterOnly] - Use Flutter-only implementation (no native code)
  static Future<void> initialize({
    required SDKConfig config,
    bool useFlutterOnly = false,
  }) async {
    _config = config;
    _useFlutterOnly = useFlutterOnly;

    SDKLogger.setEnabled(config.enableLogging);
    SDKLogger.setDebugMode(config.enableDebugMode);

    if (_debugPlatformOverride != null) {
      _platform = _debugPlatformOverride!;
    } else if (useFlutterOnly) {
      _platform = FlutterOnlyBidscube();
    } else {
      _platform = MethodChannelBidscube();
    }

    await _platform.initialize(config: config);
    _isInitialized = true;
  }

  /// Check if SDK is initialized
  static bool get isInitialized => _isInitialized;

  /// Get current SDK configuration
  static SDKConfig? get config => _config;

  /// Check if using Flutter-only mode
  static bool get isFlutterOnly => _useFlutterOnly;

  /// Get Banner Ad View
  ///
  /// [placementId] - Unique placement identifier
  /// [callback] - Ad callback handler
  /// [position] - Ad position override
  static Future<Widget> getBannerAdView(
    String placementId, {
    AdCallback? callback,
    AdPosition position = AdPosition.unknown,
    double? borderRadius,
  }) async {
    _checkInitialized();
    return await _platform.getBannerAdView(
      placementId,
      callback,
      position,
      borderRadius,
    );
  }

  /// Historical API — identical to [getInterstitialVideoAdView] (non-reward).
  ///
  /// [placementId] - Unique placement identifier
  /// [callback] - Ad callback handler
  /// [position] - Ad position override
  static Future<Widget> getVideoAdView(
    String placementId, {
    AdCallback? callback,
    AdPosition position = AdPosition.unknown,
    double? borderRadius,
    String? vastXmlOverride,
    VoidCallback? onDismiss,
  }) async {
    _checkInitialized();
    return await _platform.getInterstitialVideoAdView(
      placementId,
      callback,
      position,
      borderRadius,
      vastXmlOverride,
      onDismiss,
    );
  }

  /// Interstitial (non-reward) video ad view — same semantics as legacy [getVideoAdView].
  static Future<Widget> getInterstitialVideoAdView(
    String placementId, {
    AdCallback? callback,
    AdPosition position = AdPosition.unknown,
    double? borderRadius,
    String? vastXmlOverride,
    VoidCallback? onDismiss,
  }) async {
    _checkInitialized();
    return await _platform.getInterstitialVideoAdView(
      placementId,
      callback,
      position,
      borderRadius,
      vastXmlOverride,
      onDismiss,
    );
  }

  /// Rewarded video ad view ([AdCallback.onUserRewarded] only after completion).
  static Future<Widget> getRewardedVideoAdView(
    String placementId, {
    AdCallback? callback,
    AdPosition position = AdPosition.unknown,
    double? borderRadius,
    String? vastXmlOverride,
    VoidCallback? onDismiss,
  }) async {
    _checkInitialized();
    return await _platform.getRewardedVideoAdView(
      placementId,
      callback,
      position,
      borderRadius,
      vastXmlOverride,
      onDismiss,
    );
  }

  /// Get Native Ad View
  ///
  /// [placementId] - Unique placement identifier
  /// [callback] - Ad callback handler
  /// [position] - Ad position override
  static Future<Widget> getNativeAdView(
    String placementId, {
    AdCallback? callback,
    AdPosition position = AdPosition.unknown,
    double? borderRadius,
  }) async {
    _checkInitialized();
    return await _platform.getNativeAdView(
      placementId,
      callback,
      position,
      borderRadius,
    );
  }

  /// Request Ad
  ///
  /// [placementId] - Unique placement identifier
  /// [adType] - Type of ad to request
  /// [position] - Ad position
  /// [callback] - Ad callback handler
  static Future<void> requestAd({
    required String placementId,
    required AdType adType,
    AdPosition position = AdPosition.unknown,
    AdCallback? callback,
  }) async {
    _checkInitialized();
    await _platform.requestAd(
      placementId: placementId,
      adType: adType,
      position: position,
      callback: callback,
    );
  }

  /// Set Ad Callback
  ///
  /// [placementId] - Unique placement identifier
  /// [callback] - Ad callback handler
  static Future<void> setAdCallback(
    String placementId,
    AdCallback callback,
  ) async {
    _checkInitialized();
    await _platform.setAdCallback(placementId, callback);
  }

  /// Remove Ad Callback
  ///
  /// [placementId] - Unique placement identifier
  static Future<void> removeAdCallback(String placementId) async {
    _checkInitialized();
    await _platform.removeAdCallback(placementId);
  }

  /// Check if consent is required
  static bool isConsentRequired() {
    _checkInitialized();
    return _platform.isConsentRequired();
  }

  /// Check if ads consent is granted
  static bool hasAdsConsent() {
    _checkInitialized();
    return _platform.hasAdsConsent();
  }

  /// Check if analytics consent is granted
  static bool hasAnalyticsConsent() {
    _checkInitialized();
    return _platform.hasAnalyticsConsent();
  }

  /// Request consent info update
  ///
  /// [callback] - Consent callback handler
  static Future<void> requestConsentInfoUpdate({AdCallback? callback}) async {
    _checkInitialized();
    await _platform.requestConsentInfoUpdate(callback: callback);
  }

  /// Show consent form
  ///
  /// [callback] - Consent callback handler
  static Future<void> showConsentForm({AdCallback? callback}) async {
    _checkInitialized();
    await _platform.showConsentForm(callback: callback);
  }

  /// Get consent status summary
  static String getConsentStatusSummary() {
    _checkInitialized();
    return _platform.getConsentStatusSummary();
  }

  /// Enable consent debug mode
  ///
  /// [testDeviceId] - Test device ID for debugging
  static void enableConsentDebugMode(String testDeviceId) {
    _checkInitialized();
    _platform.enableConsentDebugMode(testDeviceId);
  }

  /// Reset consent information
  static void resetConsent() {
    _checkInitialized();
    _platform.resetConsent();
  }

  /// Cleanup SDK
  static void cleanup() {
    _platform.cleanup();
    _isInitialized = false;
    _config = null;
    _videoFullscreenPolicy = VideoFullscreenPolicy.auto;
  }

  /// Get SKAdNetwork IDs from Info.plist
  ///
  /// Returns a list of SKAdNetwork identifiers configured in the app's Info.plist
  static Future<List<String>> getSKAdNetworkIds() async {
    _checkInitialized();
    return await _platform.getSKAdNetworkIds();
  }

  /// Check if SDK is initialized
  static void _checkInitialized() {
    if (!_isInitialized) {
      throw const SdkNotInitializedException();
    }
  }
}
