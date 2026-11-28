import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../platform/native_bridge.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';

/// Brand-specific advice for keeping alarms alive.
String brandGuide(String manufacturer) {
  final m = manufacturer.toLowerCase();
  if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
    return t('Xiaomi / Redmi / POCO: open Autostart and turn it on for Medicine Tracker. Then in App info > Battery saver choose "No restrictions". In Recent apps, pull the app card down to lock it.');
  }
  if (m.contains('samsung')) {
    return t('Samsung: Settings > Battery > Background usage limits > Never sleeping apps > add Medicine Tracker. Also set App info > Battery to "Unrestricted".');
  }
  if (m.contains('vivo') || m.contains('iqoo')) {
    return t('Vivo / iQOO: Settings > Battery > Background power consumption > allow Medicine Tracker. Also turn on Autostart in i Manager > App manager.');
  }
  if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) {
    return t('Oppo / Realme / OnePlus: App info > Battery usage > allow background activity and Auto launch. Lock the app in Recent apps.');
  }
  if (m.contains('motorola')) {
    return t('Motorola: App info > Battery > choose "Unrestricted".');
  }
  if (m.contains('huawei') || m.contains('honor')) {
    return t('Huawei / Honor: Settings > Battery > App launch > turn off "Manage automatically" for Medicine Tracker and allow all three options.');
  }
  return t('Set App info > Battery to "Unrestricted" so Android never stops the alarms.');
}

class ReliabilityScreen extends StatefulWidget {
  const ReliabilityScreen({super.key});

  @override
  State<ReliabilityScreen> createState() => _ReliabilityScreenState();
}

class _ReliabilityScreenState extends State<ReliabilityScreen> with WidgetsBindingObserver {
  PermissionStatus? _status;
  List<Map<String, dynamic>> _log = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await NativeBridge.status();
    final l = await NativeBridge.firedLog();
    if (mounted) {
      setState(() {
        _status = s;
        _log = l.reversed.take(30).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(t('Alarm reliability'))),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              children: [
                SectionCard(
                  color: (s.allOk ? StatusColors.taken : StatusColors.missed)
                      .withValues(alpha: 0.15),
                  child: Row(
                    children: [
                      Icon(s.allOk ? Icons.verified : Icons.warning_amber_rounded,
                          color: s.allOk ? StatusColors.taken : StatusColors.missed, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.allOk
                              ? t('Everything is set. Alarms will ring on time.')
                              : t('Fix the red items below so alarms are never missed.'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _check(t('Notifications'), t('Needed to show and ring reminders'),
                    s.notifications, () async {
                  await NativeBridge.requestNotifications();
                  await Future.delayed(const Duration(seconds: 1));
                  final again = await NativeBridge.status();
                  if (!again.notifications) await NativeBridge.openNotificationSettings();
                  _refresh();
                }),
                _check(t('Exact alarms'), t('Rings at the exact minute'), s.exactAlarms,
                    NativeBridge.openExactAlarmSettings),
                _check(t('Full-screen alerts'), t('Shows the call-style ring over the lock screen'),
                    s.fullScreen, NativeBridge.openFullScreenSettings),
                _check(t('No battery limits'), t('Stops Android from killing the alarms'),
                    s.battery, NativeBridge.openBatterySettings),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('Your phone'),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 6),
                      Text(brandGuide(s.manufacturer)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                              onPressed: NativeBridge.openAutostart,
                              child: Text(t('Open Autostart / battery'))),
                          OutlinedButton(
                              onPressed: NativeBridge.openAppSettings,
                              child: Text(t('Open App info'))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () async {
                    final sound = state.profiles.isEmpty ? '' : state.profiles.first.ringtone;
                    await NativeBridge.testRing(sound);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(t('Test ring in 10 seconds. Lock your phone now.'))));
                    }
                  },
                  icon: const Icon(Icons.notifications_active),
                  label: Text(t('Test ring in 10 seconds')),
                ),
                const SizedBox(height: 24),
                Text(t('Alarm log (last 30)'),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                if (_log.isEmpty)
                  Text(t('No alarms have rung yet.'),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                for (final e in _log) _logRow(e),
              ],
            ),
    );
  }

  Widget _check(String title, String sub, bool ok, Future<void> Function() fix) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(ok ? Icons.check_circle : Icons.cancel,
              color: ok ? StatusColors.taken : StatusColors.missed),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(sub),
          trailing: ok
              ? null
              : FilledButton.tonal(onPressed: () => fix(), child: Text(t('Fix'))),
        ),
      ),
    );
  }

  Widget _logRow(Map<String, dynamic> e) {
    final at = DateTime.fromMillisecondsSinceEpoch((e['at'] as num?)?.toInt() ?? 0);
    final fired = DateTime.fromMillisecondsSinceEpoch((e['fired'] as num?)?.toInt() ?? 0);
    final delay = fired.difference(at).inSeconds;
    final late = delay > 120;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(late ? Icons.schedule : Icons.check, size: 16,
              color: late ? StatusColors.refill : StatusColors.taken),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${formatDateShort(at)} ${formatMinutes(at.hour * 60 + at.minute)} · ${e['title'] ?? ''}'
              '${late ? ' · ${tf('{m} min late', {'m': delay ~/ 60})}' : ''}',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Red strip shown on Today when an essential permission is off.
class PermissionStrip extends StatefulWidget {
  const PermissionStrip({super.key});

  @override
  State<PermissionStrip> createState() => _PermissionStripState();
}

class _PermissionStripState extends State<PermissionStrip> with WidgetsBindingObserver {
  PermissionStatus? _s;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final s = await NativeBridge.status();
    if (mounted) setState(() => _s = s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null || !s.known || s.essentialOk) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: StatusColors.missed.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ReliabilityScreen()));
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.notifications_off, color: StatusColors.missed),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t('Alarms may not ring. Tap to fix.'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
