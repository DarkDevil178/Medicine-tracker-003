import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine.dart';
import '../native.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  bool _notif = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final on = await Native.notificationsOn();
    if (mounted) setState(() => _notif = on);
  }

  Future<void> _backup() async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/subscriptions-backup-${iso(today)}.json');
      await f.writeAsString(store.toJsonText());
      await SharePlus.instance
          .share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')]));
    } catch (_) {
      if (mounted) toast(context, 'Could not make the backup. Try again');
    }
  }

  Future<void> _restore() async {
    final text = await Native.pickText();
    if (text == null || !mounted) return;
    if (store.subs.isNotEmpty &&
        !await confirm(context, 'Replace what is here now?',
            'The backup replaces all subscriptions and history on this phone.', 'Replace')) {
      return;
    }
    try {
      await store.restore(text);
      if (mounted) toast(context, 'Backup restored');
    } on FormatException catch (e) {
      if (mounted) toast(context, '${e.message}. Nothing was changed');
    }
  }

  Future<void> _widget(String kind) async {
    final ok = await Native.pinWidget(kind);
    if (!ok && mounted) {
      toast(context, 'Hold an empty spot on your home screen, tap Widgets, then find Subscription Tracker');
    }
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final time = TimeOfDay(hour: store.remindAt ~/ 60, minute: store.remindAt % 60);
        Widget tile(String title, {String? sub, Widget? trailing, VoidCallback? onTap}) => ListTile(
              onTap: onTap,
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: sub == null ? null : Text(sub, style: TextStyle(color: p.mute, fontSize: 13.5)),
              trailing: trailing,
            );
        Widget pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: w);
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
            const Heading('Reminders'),
            Rows([
              tile('Reminder time',
                  sub: 'May arrive a few minutes late to save battery',
                  trailing: Text(time.format(context),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)), onTap: () async {
                final t = await showTimePicker(context: context, initialTime: time);
                if (t != null) {
                  store.remindAt = t.hour * 60 + t.minute;
                  store.changed();
                }
              }),
              if (!_notif)
                tile('Notifications are off',
                    sub: 'Turn them on to get reminders',
                    trailing: Icon(Icons.warning_amber_rounded, color: p.warn),
                    onTap: Native.openNotificationSettings),
            ], indent: 16),
            const Heading('Home screen widgets'),
            Rows([
              tile('Add Next payments',
                  sub: 'What is due soon and what is left this month',
                  trailing: const Icon(Icons.add),
                  onTap: () => _widget('next')),
              tile('Add 20-year total',
                  sub: 'Your stacked graph, always in view',
                  trailing: const Icon(Icons.add),
                  onTap: () => _widget('future')),
            ], indent: 16),
            const Heading('Look'),
            pad(Pick<ThemeMode>(
              options: const [
                (ThemeMode.system, 'Same as phone'),
                (ThemeMode.light, 'Light'),
                (ThemeMode.dark, 'Dark'),
              ],
              selected: (t) => t == store.theme,
              onTap: (t) {
                store.theme = t;
                store.changed();
              },
            )),
            const Heading('Currency'),
            pad(Pick<String>(
              options: const [('₹', '₹ Rupee'), (r'$', r'$ Dollar'), ('€', '€ Euro'), ('£', '£ Pound')],
              selected: (s) => s == store.symbol,
              onTap: store.setSymbol,
            )),
            const SizedBox(height: 8),
            pad(Text('Changes the symbol only. Amounts are not converted.',
                style: TextStyle(fontSize: 13.5, color: p.mute))),
            const Heading('Your data'),
            Rows([
              tile('Back up', sub: 'Save a file to Drive, WhatsApp or anywhere', onTap: _backup),
              tile('Restore from a backup', onTap: _restore),
              if (store.subs.isNotEmpty)
                tile('Erase everything', onTap: () async {
                  if (await confirm(context, 'Erase everything?',
                      'All subscriptions and history are removed from this phone. This cannot be undone.', 'Erase')) {
                    store.eraseAll();
                  }
                }),
            ], indent: 16),
            const SizedBox(height: 12),
            pad(Text('Works offline. No account, and nothing leaves this phone unless you share it.',
                style: TextStyle(fontSize: 13.5, height: 1.4, color: p.mute))),
          ]),
        );
      });
}
