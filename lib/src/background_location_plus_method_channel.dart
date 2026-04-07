part of '../background_location_plus.dart';

class MethodChannelBackgroundLocationPlus {
  static const MethodChannel _method = MethodChannel(
    'background_location_plus/methods',
  );
  static const EventChannel _event = EventChannel(
    'background_location_plus/events',
  );

  StreamController<Map<String, dynamic>>? _locController;
  StreamSubscription<dynamic>? _eventSubscription;
  bool _initialized = false;

  Future<void> configure({
    double? distanceFilter,
    int? timeInterval,
    String? accuracy,
    String? notificationTitle,
    String? notificationText,
    String? notificationIconName,
  }) async {
    await _method.invokeMethod("configure", {
      if (distanceFilter != null) "distanceFilter": distanceFilter,
      if (timeInterval != null) "timeInterval": timeInterval,
      if (accuracy != null) "accuracy": accuracy,
      if (notificationTitle != null) "notificationTitle": notificationTitle,
      if (notificationText != null) "notificationText": notificationText,
      if (notificationIconName != null)
        "notificationIconName": notificationIconName,
    });
  }

  Future<void> initialize(Map<String, dynamic> config) async {
    if (_initialized) return;
    _initialized = true;

    await _method.invokeMethod('initialize', config);

    _locController ??= StreamController<Map<String, dynamic>>.broadcast();
    _eventSubscription = _event.receiveBroadcastStream().listen(
      (dynamic event) {
        if (event is Map) {
          _locController?.add(Map<String, dynamic>.from(event));
        }
      },
      onError: (err) {
        _locController?.addError(err);
      },
    );
  }

  Future<bool> start() async {
    final res = await _method.invokeMethod('start');
    return res == true;
  }

  Future<bool> stop() async {
    final res = await _method.invokeMethod('stop');
    return res == true;
  }

  Stream<Map<String, dynamic>> get onLocation {
    _locController ??= StreamController<Map<String, dynamic>>.broadcast();
    return _locController!.stream;
  }

  Future<bool> isRunning() async {
    final res = await _method.invokeMethod('isRunning');
    return res == true;
  }

  Future<bool> requestPermissions() async {
    final res = await _method.invokeMethod('requestPermissions');
    return res == true;
  }

  Future<void> openAppSettings() async {
    await _method.invokeMethod('openAppSettings');
  }

  Future<void> dispose() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    await _locController?.close();
    _locController = null;
    _initialized = false;
  }
}
