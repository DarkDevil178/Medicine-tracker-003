import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine.dart';
import '../icons.dart';
import '../native.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'welcome_screen.dart' show MoodPicker;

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
      store.welcomed = true;
      store.changed();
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

  Future<void> _rename() async {
    final c = TextEditingController(text: store.name);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('What should we call you?'),
        content: TextField(
            controller: c,
            autofocus: true,
            maxLength: 20,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Your first name', counterText: '')),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [Cta('Save', wide: false, onTap: () => Navigator.pop(ctx, c.text.trim()))],
      ),
    );
    if (v != null) {
      store.name = v;
      store.changed();
    }
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final time = TimeOfDay(hour: store.remindAt ~/ 60, minute: store.remindAt % 60);
        Widget row(IconData icon, String title, {String? sub, String? value, Color? color, VoidCallback? onTap}) =>
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(children: [
                  Icon(icon, size: 24, color: color ?? p.mute),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title,
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, color: color)),
                      if (sub != null) ...[
                        const SizedBox(height: 2),
                        Text(sub, style: TextStyle(fontSize: 14, height: 1.35, color: p.mute)),
                      ],
                    ]),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: 12),
                    Text(value,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.accentInk)),
                  ],
                ]),
              ),
            );
        Widget pad(Widget w) =>
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: w);
        Widget note(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Text(t, style: TextStyle(fontSize: 14, height: 1.4, color: p.mute)),
            );

        return Scaffold(
          body: PlainPage(title: 'Settings', leading: const BackBtn(), bottom: 40, children: [
            Block([
              row(Ph.user, 'Your name',
                  value: store.name.isEmpty ? 'Add' : store.name, onTap: _rename),
            ]),
            const Title2('Sky'),
            pad(const MoodPicker()),
            const SizedBox(height: 18),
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
            const Title2('Reminders'),
            Block([
              row(Ph.clock, 'Reminder time',
                  sub: 'Can arrive a few minutes late to save battery',
                  value: time.format(context), onTap: () async {
                final t = await showTimePicker(context: context, initialTime: time);
                if (t != null) {
                  store.remindAt = t.hour * 60 + t.minute;
                  store.changed();
                }
              }),
              if (!_notif)
                row(Ph.bellSlash, 'Notifications are off',
                    sub: 'Turn them on to get reminders',
                    color: p.warnInk,
                    onTap: Native.openNotificationSettings),
            ]),
            const Title2('Home screen widgets'),
            Block([
              row(Ph.listBullets, 'Next payments',
                  sub: 'What is due soon and what is left this month',
                  value: 'Add',
                  onTap: () => _widget('next')),
              row(Ph.chartLineUp, '20-year total',
                  sub: 'Your stacked graph, always in view',
                  value: 'Add',
                  onTap: () => _widget('future')),
            ]),
            const Title2('Currency'),
            pad(Pick<String>(
              options: const [('₹', '₹ Rupee'), (r'$', r'$ Dollar'), ('€', '€ Euro'), ('£', '£ Pound')],
              selected: (s) => s == store.symbol,
              onTap: store.setSymbol,
            )),
            note('Changes the symbol only. Amounts are not converted.'),
            const Title2('Your data'),
            Block([
              row(Ph.uploadSimple, 'Back up', sub: 'Save a file to Drive, WhatsApp or anywhere', onTap: _backup),
              row(Ph.downloadSimple, 'Restore from a backup', onTap: _restore),
              if (store.subs.isNotEmpty)
                row(Ph.eraser, 'Erase everything', color: p.badInk, onTap: () async {
                  if (await confirm(
                      context,
                      'Erase everything?',
                      'All subscriptions and history are removed from this phone. This cannot be undone.',
                      'Erase')) {
                    store.eraseAll();
                  }
                }),
            ]),
            note('Works offline. No account, and nothing leaves this phone unless you share it.'),
          ]),
        );
      });
}
