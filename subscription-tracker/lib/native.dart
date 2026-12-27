import 'package:flutter/services.dart';

/// Calls into the Android side: reminders, widgets, file picker.
/// Every call is safe to make where Android is not there (tests).
class Native {
  static const _ch = MethodChannel('subs/native');

  static Future<T?> _call<T>(String m, [Object? args]) async {
    try {
      return await _ch.invokeMethod<T>(m, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> syncReminders(String json) => _call('syncReminders', json);
  static Future<void> updateWidgets(String json) => _call('updateWidgets', json);
  static Future<bool> notificationsOn() async =>
      await _call<bool>('notificationsOn') ?? true;
  static Future<void> requestNotifications() => _call('requestNotifications');
  static Future<void> openNotificationSettings() => _call('openNotificationSettings');

  /// Asks the launcher to add a widget. False when it can't.
  static Future<bool> pinWidget(String kind) async =>
      await _call<bool>('pinWidget', kind) ?? false;

  /// Lets the user pick a file and returns its text.
  static Future<String?> pickText() => _call<String>('pickText');
}
