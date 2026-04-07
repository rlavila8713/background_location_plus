import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:background_location_plus/background_location_plus.dart';

/// Unit tests for the Dart layer of background_location_plus.
///
/// These mock the MethodChannel so they run on the host (no device needed).
///   flutter test test/background_location_plus_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('background_location_plus/methods');

  late List<MethodCall> calls;
  late dynamic Function(MethodCall) resultFor;

  setUp(() {
    calls = [];
    resultFor = (_) => null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'initialize':
          return null;
        case 'configure':
          return true;
        case 'start':
          return true;
        case 'stop':
          return true;
        case 'isRunning':
          return resultFor(call);
        case 'requestPermissions':
          return resultFor(call);
        case 'openAppSettings':
          return null;
        default:
          return null;
      }
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
    await BackgroundLocationPlus.dispose();
  });

  // ─── initialize ────────────────────────────────────────────────────

  group('initialize', () {
    test('sends initialize method call', () async {
      await BackgroundLocationPlus.initialize();
      expect(calls.map((c) => c.method), contains('initialize'));
    });

    test('only sends one native call even when called twice', () async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.initialize();

      final initCalls = calls.where((c) => c.method == 'initialize');
      expect(initCalls.length, 1);
    });

    test('sends native call again after dispose + re-init', () async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();

      final initCalls = calls.where((c) => c.method == 'initialize');
      expect(initCalls.length, 2);
    });
  });

  // ─── configure ─────────────────────────────────────────────────────

  group('configure', () {
    test('sends all params when provided', () async {
      await BackgroundLocationPlus.configure(
        accuracy: 'best',
        timeInterval: 5,
        distanceFilter: 10,
        notificationTitle: 'Title',
        notificationText: 'Text',
      );

      final configCall = calls.firstWhere((c) => c.method == 'configure');
      final args = configCall.arguments as Map;

      expect(args['accuracy'], 'best');
      expect(args['timeInterval'], 5);
      expect(args['distanceFilter'], 10.0);
      expect(args['notificationTitle'], 'Title');
      expect(args['notificationText'], 'Text');
    });

    test('sends only non-null params', () async {
      await BackgroundLocationPlus.configure(accuracy: 'low');

      final configCall = calls.firstWhere((c) => c.method == 'configure');
      final args = configCall.arguments as Map;

      expect(args['accuracy'], 'low');
      expect(args.containsKey('timeInterval'), isFalse);
      expect(args.containsKey('distanceFilter'), isFalse);
      expect(args.containsKey('notificationTitle'), isFalse);
    });

    test('sends empty map when no params given', () async {
      await BackgroundLocationPlus.configure();

      final configCall = calls.firstWhere((c) => c.method == 'configure');
      final args = configCall.arguments as Map;

      expect(args, isEmpty);
    });
  });

  // ─── start / stop ──────────────────────────────────────────────────

  group('start', () {
    test('sends start and returns true', () async {
      final result = await BackgroundLocationPlus.start();
      expect(result, isTrue);
      expect(calls.map((c) => c.method), contains('start'));
    });
  });

  group('stop', () {
    test('sends stop and returns true', () async {
      final result = await BackgroundLocationPlus.stop();
      expect(result, isTrue);
      expect(calls.map((c) => c.method), contains('stop'));
    });
  });

  // ─── isRunning ─────────────────────────────────────────────────────

  group('isRunning', () {
    test('returns false when native returns false', () async {
      resultFor = (_) => false;
      final result = await BackgroundLocationPlus.isRunning();
      expect(result, isFalse);
    });

    test('returns true when native returns true', () async {
      resultFor = (_) => true;
      final result = await BackgroundLocationPlus.isRunning();
      expect(result, isTrue);
    });

    test('returns false when native returns null', () async {
      resultFor = (_) => null;
      final result = await BackgroundLocationPlus.isRunning();
      expect(result, isFalse);
    });
  });

  // ─── requestPermissions ────────────────────────────────────────────

  group('requestPermissions', () {
    test('returns true when native returns true', () async {
      resultFor = (_) => true;
      final result = await BackgroundLocationPlus.requestPermissions();
      expect(result, isTrue);
    });

    test('returns false when native returns false', () async {
      resultFor = (_) => false;
      final result = await BackgroundLocationPlus.requestPermissions();
      expect(result, isFalse);
    });

    test('returns false when native returns null', () async {
      resultFor = (_) => null;
      final result = await BackgroundLocationPlus.requestPermissions();
      expect(result, isFalse);
    });
  });

  // ─── openAppSettings ───────────────────────────────────────────────

  group('openAppSettings', () {
    test('sends openAppSettings method call', () async {
      await BackgroundLocationPlus.openAppSettings();
      expect(calls.map((c) => c.method), contains('openAppSettings'));
    });
  });

  // ─── onLocation stream ────────────────────────────────────────────

  group('onLocation', () {
    test('returns a broadcast stream', () {
      final stream = BackgroundLocationPlus.onLocation;
      expect(stream.isBroadcast, isTrue);
    });

    test('stream emits data pushed via event channel', () async {
      await BackgroundLocationPlus.initialize();

      final events = <Map<String, dynamic>>[];
      final sub = BackgroundLocationPlus.onLocation.listen(events.add);

      final data = const StandardMethodCodec().encodeSuccessEnvelope({
        'latitude': 37.7749,
        'longitude': -122.4194,
        'accuracy': 5.0,
        'speed': 1.2,
        'timestamp': 1700000000000,
      });

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'background_location_plus/events',
        data,
        (ByteData? reply) {},
      );

      await Future<void>.delayed(const Duration(milliseconds: 100));

      await sub.cancel();

      expect(events, hasLength(1));
      expect(events.first['latitude'], 37.7749);
      expect(events.first['longitude'], -122.4194);
      expect(events.first['accuracy'], 5.0);
      expect(events.first['speed'], 1.2);
      expect(events.first['timestamp'], 1700000000000);
    });

    test('multiple listeners receive the same event (broadcast)', () async {
      await BackgroundLocationPlus.initialize();

      final events1 = <Map<String, dynamic>>[];
      final events2 = <Map<String, dynamic>>[];
      final sub1 = BackgroundLocationPlus.onLocation.listen(events1.add);
      final sub2 = BackgroundLocationPlus.onLocation.listen(events2.add);

      final data = const StandardMethodCodec().encodeSuccessEnvelope({
        'latitude': 40.0,
        'longitude': -74.0,
        'accuracy': 10.0,
        'speed': 0.0,
        'timestamp': 1700000001000,
      });

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'background_location_plus/events',
        data,
        (ByteData? reply) {},
      );

      await Future<void>.delayed(const Duration(milliseconds: 100));

      await sub1.cancel();
      await sub2.cancel();

      expect(events1, hasLength(1));
      expect(events2, hasLength(1));
      expect(events1.first['latitude'], events2.first['latitude']);
    });

    test('ignores non-map events from native', () async {
      await BackgroundLocationPlus.initialize();

      final events = <Map<String, dynamic>>[];
      final sub = BackgroundLocationPlus.onLocation.listen(events.add);

      final strEvent = const StandardMethodCodec()
          .encodeSuccessEnvelope('not a map');

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'background_location_plus/events',
        strEvent,
        (ByteData? reply) {},
      );

      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();

      expect(events, isEmpty);
    });
  });

  // ─── dispose ───────────────────────────────────────────────────────

  group('dispose', () {
    test('completes without error', () async {
      await BackgroundLocationPlus.initialize();
      await expectLater(BackgroundLocationPlus.dispose(), completes);
    });

    test('double dispose is safe', () async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.dispose();
      await expectLater(BackgroundLocationPlus.dispose(), completes);
    });
  });

  // ─── Full lifecycle ────────────────────────────────────────────────

  group('Full lifecycle', () {
    test('init → configure → start → stop → dispose', () async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.configure(
        accuracy: 'best',
        timeInterval: 5,
        distanceFilter: 10,
      );
      await BackgroundLocationPlus.start();
      await BackgroundLocationPlus.stop();
      await BackgroundLocationPlus.dispose();

      final methods = calls.map((c) => c.method).toList();
      expect(methods, containsAllInOrder([
        'initialize',
        'configure',
        'start',
        'stop',
      ]));
    });
  });
}
