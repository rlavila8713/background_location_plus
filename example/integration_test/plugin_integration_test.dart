import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:background_location_plus/background_location_plus.dart';

/// Integration tests for background_location_plus.
///
/// Run on a real device or emulator:
///   flutter test integration_test/plugin_integration_test.dart
///
/// For full location tests grant permissions beforehand:
///   Android: `adb shell pm grant <pkg> android.permission.ACCESS_FINE_LOCATION`
///   iOS:    Set location simulation in the scheme or approve the dialog manually.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ─── GROUP 1: Initialization ───────────────────────────────────────

  group('Initialization', () {
    testWidgets('initialize completes without throwing', (tester) async {
      await BackgroundLocationPlus.dispose();
      await expectLater(
        BackgroundLocationPlus.initialize(),
        completes,
      );
    });

    testWidgets('initialize is idempotent (safe to call twice)', (tester) async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
      await expectLater(
        BackgroundLocationPlus.initialize(),
        completes,
      );
    });

    testWidgets('dispose and re-initialize works', (tester) async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.dispose();
      await expectLater(
        BackgroundLocationPlus.initialize(),
        completes,
      );
    });
  });

  // ─── GROUP 2: Configuration ────────────────────────────────────────

  group('Configuration', () {
    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
    });

    testWidgets('configure with all params completes', (tester) async {
      await expectLater(
        BackgroundLocationPlus.configure(
          accuracy: 'best',
          timeInterval: 5,
          distanceFilter: 10,
          notificationTitle: 'Test title',
          notificationText: 'Test text',
        ),
        completes,
      );
    });

    testWidgets('configure with partial params completes', (tester) async {
      await expectLater(
        BackgroundLocationPlus.configure(accuracy: 'low'),
        completes,
      );
    });

    testWidgets('configure with no params completes', (tester) async {
      await expectLater(
        BackgroundLocationPlus.configure(),
        completes,
      );
    });

    testWidgets('configure with balanced accuracy', (tester) async {
      await expectLater(
        BackgroundLocationPlus.configure(accuracy: 'balanced'),
        completes,
      );
    });

    testWidgets('configure with unknown accuracy falls back', (tester) async {
      await expectLater(
        BackgroundLocationPlus.configure(accuracy: 'unknown_value'),
        completes,
      );
    });
  });

  // ─── GROUP 3: State (before tracking) ──────────────────────────────

  group('State before tracking', () {
    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
    });

    testWidgets('isRunning returns false before start', (tester) async {
      final running = await BackgroundLocationPlus.isRunning();
      expect(running, isFalse);
    });

    testWidgets('onLocation is a broadcast stream', (tester) async {
      final stream = BackgroundLocationPlus.onLocation;
      expect(stream, isA<Stream<Map<String, dynamic>>>());
      expect(stream.isBroadcast, isTrue);
    });

    testWidgets('stop returns true even when not running', (tester) async {
      final result = await BackgroundLocationPlus.stop();
      expect(result, isTrue);
    });
  });

  // ─── GROUP 4: Permissions ──────────────────────────────────────────

  group('Permissions', () {
    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
    });

    testWidgets('requestPermissions returns a boolean', (tester) async {
      final result = await BackgroundLocationPlus.requestPermissions();
      expect(result, isA<bool>());
    });

    testWidgets('openAppSettings completes without error', (tester) async {
      // openAppSettings launches an intent/URL — just verify no crash.
      await expectLater(
        BackgroundLocationPlus.openAppSettings(),
        completes,
      );
    });
  });

  // ─── GROUP 5: Start / Stop lifecycle ───────────────────────────────
  //
  // These require location permission to be granted BEFORE running.
  //   Android emulator: adb shell pm grant <pkg> android.permission.ACCESS_FINE_LOCATION && \
  //                     adb shell pm grant <pkg> android.permission.ACCESS_COARSE_LOCATION && \
  //                     adb shell pm grant <pkg> android.permission.ACCESS_BACKGROUND_LOCATION
  //   iOS simulator:    Simulated Location set in Xcode scheme.

  group('Start / Stop lifecycle (requires permissions)', () {
    late bool permissionsGranted;

    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.configure(
        accuracy: 'best',
        timeInterval: 1,
        distanceFilter: 0,
      );
      permissionsGranted = await BackgroundLocationPlus.requestPermissions();
    });

    tearDownAll(() async {
      if (permissionsGranted) {
        await BackgroundLocationPlus.stop();
      }
    });

    testWidgets('start returns true', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }
      final started = await BackgroundLocationPlus.start();
      expect(started, isTrue);
    });

    testWidgets('isRunning returns true after start', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }
      await BackgroundLocationPlus.start();

      // Small delay for the native service to settle
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final running = await BackgroundLocationPlus.isRunning();
      expect(running, isTrue);
    });

    testWidgets('stop returns true and isRunning becomes false', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }
      await BackgroundLocationPlus.start();
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final stopped = await BackgroundLocationPlus.stop();
      expect(stopped, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 500));

      final running = await BackgroundLocationPlus.isRunning();
      expect(running, isFalse);
    });

    testWidgets('start → configure (hot reload) → stop', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }

      await BackgroundLocationPlus.start();
      await Future<void>.delayed(const Duration(milliseconds: 500));

      await expectLater(
        BackgroundLocationPlus.configure(
          accuracy: 'low',
          timeInterval: 10,
          distanceFilter: 50,
          notificationTitle: 'Updated',
          notificationText: 'Config changed while running',
        ),
        completes,
      );

      final running = await BackgroundLocationPlus.isRunning();
      expect(running, isTrue);

      await BackgroundLocationPlus.stop();
    });

    testWidgets('double start is safe', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }
      await BackgroundLocationPlus.start();
      await expectLater(BackgroundLocationPlus.start(), completion(isTrue));
      await BackgroundLocationPlus.stop();
    });

    testWidgets('double stop is safe', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }
      await BackgroundLocationPlus.start();
      await BackgroundLocationPlus.stop();
      await expectLater(BackgroundLocationPlus.stop(), completion(isTrue));
    });
  });

  // ─── GROUP 6: Location stream ──────────────────────────────────────
  //
  // Needs permissions AND a location source (real GPS or simulator).
  // On Android emulator: use `adb emu geo fix <lon> <lat>`.
  // On iOS simulator:    use Debug ▸ Location ▸ Custom Location.

  group('Location stream (requires permissions + location source)', () {
    late bool permissionsGranted;

    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.configure(
        accuracy: 'best',
        timeInterval: 1,
        distanceFilter: 0,
      );
      permissionsGranted = await BackgroundLocationPlus.requestPermissions();
    });

    tearDownAll(() async {
      await BackgroundLocationPlus.stop();
    });

    testWidgets('receives at least one location event within 15 seconds',
        (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }

      final completer = Completer<Map<String, dynamic>>();
      final sub = BackgroundLocationPlus.onLocation.listen((loc) {
        if (!completer.isCompleted && loc.containsKey('latitude')) {
          completer.complete(loc);
        }
      });

      await BackgroundLocationPlus.start();

      final loc = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => <String, dynamic>{},
      );

      await sub.cancel();
      await BackgroundLocationPlus.stop();

      if (loc.isEmpty) {
        markTestSkipped(
          'No location received in 15s — ensure device has a location source',
        );
        return;
      }

      expect(loc, containsPair('latitude', isA<double>()));
      expect(loc, containsPair('longitude', isA<double>()));
      expect(loc, containsPair('accuracy', isA<double>()));
      expect(loc, containsPair('speed', isA<double>()));
      expect(loc, contains('timestamp'));
    });

    testWidgets('location data has valid coordinate ranges', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }

      final completer = Completer<Map<String, dynamic>>();
      final sub = BackgroundLocationPlus.onLocation.listen((loc) {
        if (!completer.isCompleted && loc.containsKey('latitude')) {
          completer.complete(loc);
        }
      });

      await BackgroundLocationPlus.start();

      final loc = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => <String, dynamic>{},
      );

      await sub.cancel();
      await BackgroundLocationPlus.stop();

      if (loc.isEmpty) {
        markTestSkipped('No location received');
        return;
      }

      final lat = loc['latitude'] as double;
      final lon = loc['longitude'] as double;
      final acc = loc['accuracy'] as double;

      expect(lat, inInclusiveRange(-90.0, 90.0));
      expect(lon, inInclusiveRange(-180.0, 180.0));
      expect(acc, greaterThanOrEqualTo(0.0));
    });

    testWidgets('receives multiple events when tracking', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }

      final events = <Map<String, dynamic>>[];
      final sub = BackgroundLocationPlus.onLocation.listen((loc) {
        if (loc.containsKey('latitude')) {
          events.add(loc);
        }
      });

      await BackgroundLocationPlus.start();

      // Wait up to 20 seconds for at least 2 events
      for (var i = 0; i < 20 && events.length < 2; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }

      await sub.cancel();
      await BackgroundLocationPlus.stop();

      if (events.length < 2) {
        markTestSkipped(
          'Only ${events.length} event(s) received — need at least 2',
        );
        return;
      }

      expect(events.length, greaterThanOrEqualTo(2));
      for (final e in events) {
        expect(e, containsPair('latitude', isA<double>()));
        expect(e, containsPair('longitude', isA<double>()));
      }
    });

    testWidgets('stream stops delivering events after stop()', (tester) async {
      if (!permissionsGranted) {
        markTestSkipped('Location permissions not granted');
        return;
      }

      var receivedAfterStop = false;
      await BackgroundLocationPlus.start();
      await Future<void>.delayed(const Duration(seconds: 2));

      await BackgroundLocationPlus.stop();
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final sub = BackgroundLocationPlus.onLocation.listen((loc) {
        if (loc.containsKey('latitude')) {
          receivedAfterStop = true;
        }
      });

      await Future<void>.delayed(const Duration(seconds: 3));
      await sub.cancel();

      expect(receivedAfterStop, isFalse);
    });
  });

  // ─── GROUP 7: Platform-specific behavior ───────────────────────────

  group('Platform-specific', () {
    setUpAll(() async {
      await BackgroundLocationPlus.dispose();
      await BackgroundLocationPlus.initialize();
    });

    testWidgets('Android: notification parameters accepted', (tester) async {
      if (!Platform.isAndroid) {
        markTestSkipped('Android-only test');
        return;
      }
      await expectLater(
        BackgroundLocationPlus.configure(
          notificationTitle: 'Custom Title',
          notificationText: 'Custom body text',
        ),
        completes,
      );
    });

    testWidgets('iOS: configure accuracy mappings', (tester) async {
      if (!Platform.isIOS) {
        markTestSkipped('iOS-only test');
        return;
      }
      for (final acc in ['best', 'balanced', 'low']) {
        await expectLater(
          BackgroundLocationPlus.configure(accuracy: acc),
          completes,
        );
      }
    });
  });

  // ─── GROUP 8: Dispose & cleanup ────────────────────────────────────

  group('Dispose', () {
    testWidgets('dispose completes without error', (tester) async {
      await BackgroundLocationPlus.initialize();
      await expectLater(
        BackgroundLocationPlus.dispose(),
        completes,
      );
    });

    testWidgets('dispose then re-init restores full functionality', (tester) async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.dispose();

      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.configure(accuracy: 'best');

      final running = await BackgroundLocationPlus.isRunning();
      expect(running, isFalse);

      final stream = BackgroundLocationPlus.onLocation;
      expect(stream.isBroadcast, isTrue);
    });

    testWidgets('double dispose is safe', (tester) async {
      await BackgroundLocationPlus.initialize();
      await BackgroundLocationPlus.dispose();
      await expectLater(
        BackgroundLocationPlus.dispose(),
        completes,
      );
    });
  });
}
