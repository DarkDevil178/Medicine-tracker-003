import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../logic/schedule_engine.dart';
import '../platform/native_bridge.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'today_screen.dart';

/// Full-screen, call-style page shown when medicines are due.
class RingScreen extends StatefulWidget {
  const RingScreen({super.key, required this.at, required this.notifId, this.test = false});
  final DateTime at;
  final int notifId;
  final bool test;

  @override
  State<RingScreen> createState() => _RingScreenState();
}

class _RingScreenState extends State<RingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
        ..repeat();
  bool _closing = false;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// Snooze attempts left: 2 before the first ring, 1 after it, 0 after both.
  int get _snoozesLeft {
    final since = DateTime.now().difference(widget.at).inMinutes;
    if (since < 10) return 2;
    if (since < 15) return 1;
    return 0;
  }

  Future<void> _close({bool toBack = true}) async {
    if (_closing) return;
    _closing = true;
    await NativeBridge.stopRinging(widget.notifId);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (toBack) {
      await NativeBridge.moveToBack();
    } else {
      await NativeBridge.releaseLock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    final all = widget.test
        ? <PlannedDose>[]
        : state.dosesForDay(dateOnly(widget.at)).where((d) => d.at == widget.at).toList();
    final pending = all
        .where((d) => state.logFor(d) == null || state.logFor(d)!.status == DoseStatus.missed)
        .toList();

    if (!widget.test && all.isNotEmpty && pending.isEmpty && !_closing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    }

    final profiles = <Profile>[];
    for (final d in all) {
      if (!profiles.any((p) => p.id == d.profile.id)) profiles.add(d.profile);
    }
    final first = profiles.isEmpty ? null : profiles.first;
    final color = first == null ? scheme.primary : profileColor(context, first);
    final who = profiles.map((p) => p.name).join(' & ');
    final timeText = formatMinutes(widget.at.hour * 60 + widget.at.minute);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                deepen(color, 0.2),
                deepen(Color.lerp(AppColors.of(context).accent2, Colors.black, 0.35)!, 0.12),
              ],
            ),
          ),
          child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                height: 200,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _RingsPainter(_pulse.value, Colors.white),
                      child: child,
                    );
                  },
                  child: Center(
                    child: first == null
                        ? AnimatedAvatar(avatar: 9, color: color, size: 110)
                        : AnimatedAvatar(avatar: first.avatar, color: color, size: 110),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.test
                    ? t('Test alarm')
                    : tf('Time for {name}\'s medicines', {'name': who}),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(timeText,
                    style: const TextStyle(
                        fontSize: 18, color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: widget.test
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          t('If you heard the ring with the phone locked, reminders will work.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final p in profiles) ...[
                            if (profiles.length > 1)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                                child: Row(
                                  children: [
                                    ProfileAvatar(profile: p, size: 26),
                                    const SizedBox(width: 8),
                                    Text(p.name,
                                        style: const TextStyle(
                                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                                  ],
                                ),
                              ),
                            for (final d in all.where((x) => x.profile.id == p.id))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _RingRow(dose: d),
                              ),
                          ],
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    if (!widget.test && pending.isNotEmpty)
                      GradientButton(
                        label: pending.length > 1 ? t('Take all') : t('Taken'),
                        icon: Icons.check_circle_rounded,
                        height: 66,
                        fontSize: 20,
                        gradient: const LinearGradient(colors: [Colors.white, Color(0xFFF1F3FF)]),
                        foreground: deepen(color, 0.2),
                        onPressed: () async {
                          for (final d in pending) {
                            await state.markDose(d, DoseStatus.taken);
                          }
                        },
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (!widget.test && _snoozesLeft > 0)
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(56),
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                                  side: BorderSide(color: Colors.white.withValues(alpha: 0.35))),
                              onPressed: () => _close(),
                              icon: const Icon(Icons.snooze),
                              label: Text(_snoozesLeft == 2
                                  ? t('Snooze 10 min')
                                  : t('Snooze 5 min')),
                            ),
                          ),
                        if (!widget.test && _snoozesLeft > 0) const SizedBox(width: 10),
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                                minimumSize: const Size.fromHeight(56), foregroundColor: Colors.white),
                            onPressed: () => _close(toBack: widget.test),
                            child: Text(widget.test ? t('Close') : t('Open app')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _RingRow extends StatelessWidget {
  const _RingRow({required this.dose});
  final PlannedDose dose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final m = dose.medicine;
    final log = state.logFor(dose);
    return SectionCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PillIcon(medicine: m, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.displayName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(
                  [m.doseText, if (m.purpose.isNotEmpty) m.purpose].join(' · '),
                  style: const TextStyle(fontSize: 15),
                ),
                Text(dose.foodLabel,
                    style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant)),
                if (m.stock != null && m.stock! <= 0)
                  Text(t('Stock: 0'),
                      style: const TextStyle(color: StatusColors.missed, fontSize: 13)),
              ],
            ),
          ),
          if (log == null || log.status == DoseStatus.missed) ...[
            IconButton(
              tooltip: t('Skip'),
              onPressed: () => skipWithReason(context, dose),
              icon: const Icon(Icons.close_rounded),
            ),
            IconButton.filled(
              tooltip: t('Taken'),
              iconSize: 28,
              onPressed: () => state.markDose(dose, DoseStatus.taken),
              icon: const Icon(Icons.check_rounded),
            ),
          ] else if (log.status == DoseStatus.taken)
            const PopTick(size: 34)
          else
            StatusChip(
              label: log.status == DoseStatus.skipped ? t('Skipped') : t('Missed'),
              color: StatusColors.skipped,
            ),
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = math.min(size.width, size.height) / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final r = 55 + (maxR - 55) * p;
      final paint = Paint()
        ..color = color.withValues(alpha: (1 - p) * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6;
      canvas.drawCircle(c, r, paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t || old.color != color;
}
