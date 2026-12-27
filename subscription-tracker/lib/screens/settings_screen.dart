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
        Widget tile(IconData icon, String title, {String? sub, Color? color, Widget? trailing, VoidCallback? onTap}) => ListTile(
              onTap: onTap,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: IconBubble(icon: icon, size: 42, color: color),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: sub == null ? null : Text(sub, style: TextStyle(color: p.mute, fontSize: 13.5)),
              trailing: trailing,
            );
        Widget pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: w);
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
            const SectionHeader('Reminders'),
            Rows([
              tile(Icons.alarm_rounded, 'Reminder time',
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
                tile(Icons.notifications_off_outlined, 'Notifications are off',
                    sub: 'Turn them on to get reminders',
                    trailing: Icon(Icons.warning_amber_rounded, color: p.warn),
                    onTap: Native.openNotificationSettings),
            ]),
            const SectionHeader('Home screen widgets'),
            Rows([
              tile(Icons.view_list_rounded, 'Add Next payments',
                  sub: 'What is due soon and what is left this month',
                  trailing: const Icon(Icons.add_rounded),
                  onTap: () => _widget('next')),
              tile(Icons.stacked_line_chart_rounded, 'Add 20-year total',
                  sub: 'Your stacked graph, always in view',
                  trailing: const Icon(Icons.add_rounded),
                  onTap: () => _widget('future')),
            ]),
            const SectionHeader('Theme'),
            pad(const _Themes()),
            const SizedBox(height: 14),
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
            const SectionHeader('Currency'),
            pad(Pick<String>(
              options: const [('₹', '₹ Rupee'), (r'$', r'$ Dollar'), ('€', '€ Euro'), ('£', '£ Pound')],
              selected: (s) => s == store.symbol,
              onTap: store.setSymbol,
            )),
            const SizedBox(height: 8),
            pad(Text('Changes the symbol only. Amounts are not converted.',
                style: TextStyle(fontSize: 13.5, color: p.mute))),
            const SectionHeader('Your data'),
            Rows([
              tile(Icons.ios_share_rounded, 'Back up', sub: 'Save a file to Drive, WhatsApp or anywhere', onTap: _backup),
              tile(Icons.restore_rounded, 'Restore from a backup', onTap: _restore),
              if (store.subs.isNotEmpty)
                tile(Icons.delete_outline_rounded, 'Erase everything', onTap: () async {
                  if (await confirm(context, 'Erase everything?',
                      'All subscriptions and history are removed from this phone. This cannot be undone.', 'Erase')) {
                    store.eraseAll();
                  }
                }),
            ]),
            const SizedBox(height: 12),
            pad(Text('Works offline. No account, and nothing leaves this phone unless you share it.',
                style: TextStyle(fontSize: 13.5, height: 1.4, color: p.mute))),
          ]),
        );
      });
}

/// The six themes, each shown in its own colours.
class _Themes extends StatelessWidget {
  const _Themes();
  @override
  Widget build(BuildContext context) {
    final now = Pal.of(context);
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 20) / 3;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final t in appThemes)
          Builder(builder: (context) {
            final c = now.dark ? t.dark : t.light;
            final on = t.id == store.look;
            return Semantics(
              button: true,
              selected: on,
              label: '${t.name} theme',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () {
                  store.look = t.id;
                  store.changed();
                },
                child: Container(
                  width: w,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: on ? c.accent : now.line, width: on ? 2 : 1),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                          child: on ? Icon(Icons.check_rounded, size: 17, color: c.onAccent) : null),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                  color: c.accentSoft, borderRadius: BorderRadius.circular(9)))),
                    ]),
                    const SizedBox(height: 10),
                    FittedBox(
                      child: Text(t.name,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.text)),
                    ),
                  ]),
                ),
              ),
            );
          }),
      ]);
    });
  }
}
