import 'dart:convert';

import 'package:flutter/services.dart';

/// Calls into the Android code (alarms, permissions, widget).
class NativeBridge {
  static const _ch = MethodChannel('medtracker/native');

  static void Function()? onLaunchAvailable;

  static void init() {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'launchAvailable') onLaunchAvailable?.call();
      return null;
    });
  }

  static Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> scheduleAll(List<Map<String, Object?>> alarms) =>
      _call('scheduleAll', {'alarms': jsonEncode(alarms)});

  /// What opened the app: {type: ring|info|emergency, payload: json} or null.
  static Future<Map<String, String>?> takeLaunch() async {
    final r = await _call<Map>('takeLaunch');
    if (r == null) return null;
    return {
      'type': (r['type'] ?? '').toString(),
      'payload': (r['payload'] ?? '{}').toString(),
    };
  }

  static Future<void> stopRinging(int notifId) =>
      _call('stopRinging', {'notifId': notifId});
  static Future<void> releaseLock() => _call('releaseLock');
  static Future<void> moveToBack() => _call('moveToBack');

  static Future<PermissionStatus> status() async {
    final r = await _call<Map>('status');
    if (r == null) return PermissionStatus.unknown();
    return PermissionStatus(
      notifications: r['notifications'] == true,
      exactAlarms: r['exactAlarms'] == true,
      fullScreen: r['fullScreen'] == true,
      battery: r['battery'] == true,
      manufacturer: (r['manufacturer'] ?? '').toString(),
      sdk: (r['sdk'] as int?) ?? 0,
    );
  }

  static Future<void> requestNotifications() => _call('requestNotifications');
  static Future<void> openNotificationSettings() => _call('openNotificationSettings');
  static Future<void> openExactAlarmSettings() => _call('openExactAlarmSettings');
  static Future<void> openFullScreenSettings() => _call('openFullScreenSettings');
  static Future<void> openBatterySettings() => _call('openBatterySettings');
  static Future<void> openAppSettings() => _call('openAppSettings');
  static Future<void> openAutostart() => _call('openAutostart');
  static Future<void> testRing(String sound) => _call('testRing', {'sound': sound});

  static Future<List<Map<String, dynamic>>> firedLog() async {
    final s = await _call<String>('firedLog');
    if (s == null) return [];
    try {
      return (jsonDecode(s) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Opens the phone's sound picker. Returns {uri, title} or null.
  static Future<Map<String, String>?> pickRingtone(String current) async {
    final r = await _call<Map>('pickRingtone', {'current': current});
    if (r == null) return null;
    return {'uri': (r['uri'] ?? '').toString(), 'title': (r['title'] ?? '').toString()};
  }

  /// Opens the system file chooser; returns a local copy's path or null.
  static Future<String?> pickFile(String mime) => _call<String>('pickFile', {'mime': mime});

  static Future<void> showEmergency(String title, String body) =>
      _call('showEmergency', {'title': title, 'body': body});
  static Future<void> hideEmergency() => _call('hideEmergency');

  static Future<void> updateWidget(String title, String body) =>
      _call('updateWidget', {'title': title, 'body': body});
}

class PermissionStatus {
  final bool notifications;
  final bool exactAlarms;
  final bool fullScreen;
  final bool battery;
  final String manufacturer;
  final int sdk;
  final bool known;

  PermissionStatus({
    required this.notifications,
    required this.exactAlarms,
    required this.fullScreen,
    required this.battery,
    required this.manufacturer,
    required this.sdk,
    this.known = true,
  });

  factory PermissionStatus.unknown() => PermissionStatus(
        notifications: true,
        exactAlarms: true,
        fullScreen: true,
        battery: true,
        manufacturer: '',
        sdk: 0,
        known: false,
      );

  /// The three that stop alarms from ringing at all.
  bool get essentialOk => notifications && exactAlarms && fullScreen;
  bool get allOk => essentialOk && battery;
}
