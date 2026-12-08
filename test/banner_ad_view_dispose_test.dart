import 'package:bidscube_sdk_flutter/bidscube_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingCallback extends DefaultAdCallback {
  int failed = 0;

  @override
  void onAdFailed(String placementId, String errorCode, String errorMessage) {
    failed++;
  }
}

void main() {
  testWidgets('BannerAdView dispose cancels the pending load timer', (
    tester,
  ) async {
    final callback = _RecordingCallback();

    await tester.pumpWidget(
      MaterialApp(
        home: BannerAdView(placementId: 'banner-dispose', callback: callback),
      ),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));

    expect(callback.failed, 0);
  });
}
