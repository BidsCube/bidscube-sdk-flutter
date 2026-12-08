import 'package:bidscube_sdk_flutter/bidscube_sdk_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePlatform extends BidscubePlatform {
  bool initialized = false;
  SDKConfig? lastConfig;
  String? lastInterstitial;
  String? lastRewarded;
  String? lastBanner;
  int cleanupCount = 0;

  @override
  Future<void> initialize({required SDKConfig config}) async {
    initialized = true;
    lastConfig = config;
  }

  @override
  Future<Widget> getBannerAdView(
    String placementId,
    AdCallback? callback,
    AdPosition position, [
    double? borderRadius,
  ]) async {
    lastBanner = placementId;
    return const SizedBox(key: Key('banner'));
  }

  @override
  Future<Widget> getInterstitialVideoAdView(
    String placementId,
    AdCallback? callback,
    AdPosition position, [
    double? borderRadius,
    String? vastXmlOverride,
    VoidCallback? onDismiss,
  ]) async {
    lastInterstitial = placementId;
    return const SizedBox(key: Key('interstitial'));
  }

  @override
  Future<Widget> getRewardedVideoAdView(
    String placementId,
    AdCallback? callback,
    AdPosition position, [
    double? borderRadius,
    String? vastXmlOverride,
    VoidCallback? onDismiss,
  ]) async {
    lastRewarded = placementId;
    return const SizedBox(key: Key('rewarded'));
  }

  @override
  Future<Widget> getNativeAdView(
    String placementId,
    AdCallback? callback,
    AdPosition position, [
    double? borderRadius,
  ]) async {
    return const SizedBox(key: Key('native'));
  }

  @override
  Future<void> requestAd({
    required String placementId,
    required AdType adType,
    AdPosition position = AdPosition.unknown,
    AdCallback? callback,
  }) async {}

  @override
  Future<void> setAdCallback(String placementId, AdCallback callback) async {}

  @override
  Future<void> removeAdCallback(String placementId) async {}

  @override
  bool isConsentRequired() => false;

  @override
  bool hasAdsConsent() => true;

  @override
  bool hasAnalyticsConsent() => true;

  @override
  Future<void> requestConsentInfoUpdate({AdCallback? callback}) async {}

  @override
  Future<void> showConsentForm({AdCallback? callback}) async {}

  @override
  String getConsentStatusSummary() => 'fake';

  @override
  void enableConsentDebugMode(String testDeviceId) {}

  @override
  void resetConsent() {}

  @override
  void cleanup() {
    cleanupCount++;
    initialized = false;
  }

  @override
  Future<List<String>> getSKAdNetworkIds() async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakePlatform fake;
  late SDKConfig config;

  setUp(() {
    BidscubeSDK.debugReset();
    fake = _FakePlatform();
    config = SDKConfig.builder()
        .baseURL('https://example.test/sdk')
        .userId('user-1')
        .build();
  });

  tearDown(() {
    BidscubeSDK.debugReset();
  });

  test('APIs before initialize throw SdkNotInitializedException', () {
    expect(
      () => BidscubeSDK.getBannerAdView('p'),
      throwsA(isA<SdkNotInitializedException>()),
    );
  });

  test(
    'initialize stores config and delegates to the injected platform',
    () async {
      BidscubeSDK.debugSetPlatform(fake);
      await BidscubeSDK.initialize(config: config, useFlutterOnly: false);

      expect(BidscubeSDK.isInitialized, isTrue);
      expect(BidscubeSDK.config?.userId, 'user-1');
      expect(fake.initialized, isTrue);
      expect(fake.lastConfig?.baseURL, 'https://example.test/sdk');
    },
  );

  test('getVideoAdView delegates to interstitial', () async {
    BidscubeSDK.debugSetPlatform(fake);
    await BidscubeSDK.initialize(config: config);

    final widget = await BidscubeSDK.getVideoAdView('legacy-video');
    expect(widget.key, const Key('interstitial'));
    expect(fake.lastInterstitial, 'legacy-video');
  });

  test('getRewardedVideoAdView uses the rewarded platform entry', () async {
    BidscubeSDK.debugSetPlatform(fake);
    await BidscubeSDK.initialize(config: config);

    final widget = await BidscubeSDK.getRewardedVideoAdView('reward-1');
    expect(widget.key, const Key('rewarded'));
    expect(fake.lastRewarded, 'reward-1');
  });

  test('cleanup resets initialized state', () async {
    BidscubeSDK.debugSetPlatform(fake);
    await BidscubeSDK.initialize(config: config);
    BidscubeSDK.cleanup();

    expect(BidscubeSDK.isInitialized, isFalse);
    expect(BidscubeSDK.config, isNull);
    expect(fake.cleanupCount, greaterThan(0));
  });
}
