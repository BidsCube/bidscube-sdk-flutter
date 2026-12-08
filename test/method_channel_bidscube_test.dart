import 'package:bidscube_sdk_flutter/bidscube_sdk_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingCallback extends DefaultAdCallback {
  final List<String> loaded = [];
  final List<String> failed = [];
  String? lastErrorCode;
  String? lastErrorMessage;

  @override
  void onAdLoaded(String placementId) {
    loaded.add(placementId);
  }

  @override
  void onAdFailed(String placementId, String errorCode, String errorMessage) {
    failed.add(placementId);
    lastErrorCode = errorCode;
    lastErrorMessage = errorMessage;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(MethodChannelBidscube.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late MethodChannelBidscube platform;
  late List<MethodCall> outbound;

  setUp(() {
    outbound = [];
    platform = MethodChannelBidscube();
    messenger.setMockMethodCallHandler(channel, (call) async {
      outbound.add(call);
      switch (call.method) {
        case 'initialize':
          return 'ok';
        case 'getBannerAdView':
        case 'getInterstitialVideoAdView':
        case 'getRewardedVideoAdView':
        case 'getNativeAdView':
          return {'viewId': 'native_${call.method}'};
        case 'requestAd':
        case 'removeAdCallback':
        case 'requestConsentInfoUpdate':
        case 'showConsentForm':
          return 'ok';
        case 'getSKAdNetworkIds':
          return <String>['id1'];
        default:
          return null;
      }
    });
  });

  tearDown(() {
    platform.cleanup();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('initialize forwards SDKConfig over the method channel', () async {
    final config = SDKConfig.builder()
        .baseURL('https://example.test/sdk')
        .build();
    await platform.initialize(config: config);

    expect(outbound, isNotEmpty);
    expect(outbound.first.method, 'initialize');
    final args = outbound.first.arguments as Map;
    expect(args['baseURL'], 'https://example.test/sdk');
  });

  test(
    'getBannerAdView returns a PlatformView host when native sends viewId',
    () async {
      final widget = await platform.getBannerAdView(
        'banner-1',
        null,
        AdPosition.header,
      );
      expect(widget, isA<Widget>());
      expect(outbound.last.method, 'getBannerAdView');
    },
  );

  test(
    'getInterstitialVideoAdView and getRewardedVideoAdView send format',
    () async {
      await platform.getInterstitialVideoAdView(
        'vid-1',
        null,
        AdPosition.fullScreen,
      );
      await platform.getRewardedVideoAdView(
        'vid-2',
        null,
        AdPosition.fullScreen,
      );

      final methods = outbound.map((c) => c.method).toList();
      expect(methods, contains('getInterstitialVideoAdView'));
      expect(methods, contains('getRewardedVideoAdView'));
    },
  );

  test(
    'native onAdLoaded and onAdFailed are routed to the placement callback',
    () async {
      final callback = _RecordingCallback();
      await platform.setAdCallback('p1', callback);

      await messenger.handlePlatformMessage(
        MethodChannelBidscube.channelName,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('onAdLoaded', {'placementId': 'p1'}),
        ),
        (_) {},
      );
      await messenger.handlePlatformMessage(
        MethodChannelBidscube.channelName,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('onAdFailed', {
            'placementId': 'p1',
            'errorCode': '404',
            'errorMessage': 'gone',
          }),
        ),
        (_) {},
      );

      expect(callback.loaded, ['p1']);
      expect(callback.failed, ['p1']);
      expect(callback.lastErrorCode, '404');
      expect(callback.lastErrorMessage, 'gone');
    },
  );

  test('unknown native events do not throw', () async {
    final callback = _RecordingCallback();
    await platform.setAdCallback('p1', callback);

    await messenger.handlePlatformMessage(
      MethodChannelBidscube.channelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('notARealEvent', {'placementId': 'p1'}),
      ),
      (_) {},
    );

    expect(callback.loaded, isEmpty);
    expect(callback.failed, isEmpty);
  });

  test(
    'UNIMPLEMENTED native responses become NativeBridgeUnsupportedException',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'UNIMPLEMENTED',
          message: 'Android native Bidscube bridge is not implemented.',
        );
      });

      expect(
        () => platform.getBannerAdView('banner-1', null, AdPosition.unknown),
        throwsA(isA<NativeBridgeUnsupportedException>()),
      );
    },
  );

  test(
    'string placeholder native results are not treated as PlatformViews',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        return 'BannerAdView created for placement: x';
      });

      expect(
        () => platform.getNativeAdView('native-1', null, AdPosition.unknown),
        throwsA(isA<NativeBridgeUnsupportedException>()),
      );
    },
  );

  test(
    'missing plugin is wrapped as NativeBridgeUnsupportedException',
    () async {
      messenger.setMockMethodCallHandler(channel, null);

      expect(
        () => platform.initialize(
          config: SDKConfig.builder().baseURL('https://example.test').build(),
        ),
        throwsA(
          isA<NativeBridgeUnsupportedException>().having(
            (e) => e.isMissingPlugin,
            'isMissingPlugin',
            isTrue,
          ),
        ),
      );
    },
  );

  test('cleanup clears the method call handler', () async {
    final callback = _RecordingCallback();
    await platform.setAdCallback('p1', callback);
    platform.cleanup();

    await messenger.handlePlatformMessage(
      MethodChannelBidscube.channelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onAdLoaded', {'placementId': 'p1'}),
      ),
      (_) {},
    );

    expect(callback.loaded, isEmpty);
  });
}
