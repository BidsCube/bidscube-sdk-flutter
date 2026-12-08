import 'package:flutter/services.dart';

import 'constants.dart';

/// Thrown when a public [BidscubeSDK] API is used before [BidscubeSDK.initialize].
class SdkNotInitializedException implements Exception {
  /// Creates an exception with the SDK's standard not-initialized message.
  const SdkNotInitializedException();

  @override
  String toString() => Constants.errorMessageSDKNotInitialized;
}

/// Thrown when the native MethodChannel bridge is missing or explicitly unimplemented.
///
/// Android native ad views are not production-ready. Initialize with
/// `useFlutterOnly: true` (recommended on Android).
class NativeBridgeUnsupportedException implements Exception {
  /// Human-readable explanation of why the native call failed.
  final String message;

  /// Underlying platform error, when the failure came from a channel invoke.
  final Object? cause;

  /// Creates a native-bridge failure with [message] and optional [cause].
  const NativeBridgeUnsupportedException(this.message, [this.cause]);

  /// True when the cause is a missing plugin registration.
  bool get isMissingPlugin => cause is MissingPluginException;

  @override
  String toString() => 'NativeBridgeUnsupportedException: $message';
}
