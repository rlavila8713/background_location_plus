import 'dart:async';

import 'package:flutter/services.dart';

part 'src/background_location_plus_method_channel.dart';

class BackgroundLocationPlus {
  static final _impl = MethodChannelBackgroundLocationPlus();

  /// Initialize the native parts (optional config map). Safe to call multiple times.
  static Future<void> initialize({Map<String, dynamic>? config}) =>
      _impl.initialize(config ?? {});

  /// Configure tracking parameters. Can be called before or after [start].
  /// On Android, if tracking is active the service restarts with the new config.
  static Future<void> configure({
    String? accuracy,
    int? timeInterval,
    double? distanceFilter,
    String? notificationTitle,
    String? notificationText,
    String? notificationIconName,
  }) =>
      _impl.configure(
        accuracy: accuracy,
        timeInterval: timeInterval,
        distanceFilter: distanceFilter,
        notificationTitle: notificationTitle,
        notificationText: notificationText,
        notificationIconName: notificationIconName,
      );

  /// Start tracking (returns true if started)
  static Future<bool> start() => _impl.start();

  /// Stop tracking
  static Future<bool> stop() => _impl.stop();

  /// Stream of location events: {latitude, longitude, timestamp, accuracy, speed}
  static Stream<Map<String, dynamic>> get onLocation => _impl.onLocation;

  /// Check if tracking is active
  static Future<bool> isRunning() => _impl.isRunning();

  /// Request necessary permissions (returns true if granted)
  static Future<bool> requestPermissions() => _impl.requestPermissions();

  /// Opens app settings
  static Future<void> openAppSettings() => _impl.openAppSettings();

  /// Release native resources. Call when the plugin is no longer needed.
  static Future<void> dispose() => _impl.dispose();
}
