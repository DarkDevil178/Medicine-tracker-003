import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../data/models.dart';
import '../theme/app_themes.dart';

/// Icons used for the built-in animated avatars.
const avatarIcons = <IconData>[
  Icons.face,
  Icons.face_3,
  Icons.face_4,
  Icons.face_6,
  Icons.elderly,
  Icons.elderly_woman,
  Icons.child_care,
  Icons.pets,
  Icons.emoji_nature,
  Icons.star_rounded,
  Icons.favorite_rounded,
  Icons.local_florist,
];

AppPalette paletteOf(BuildContext context) {
  final state = context.read<AppState>();
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark ? state.theme.dark : state.theme.light;
}

Color profileColor(BuildContext context, Profile p) {
  final colors = paletteOf(context).profileColors;
  return colors[p.colorIndex % colors.length];
}

/// A round avatar that gently "breathes" and tilts.
class AnimatedAvatar extends StatefulWidget {
  const AnimatedAvatar({
    super.key,
    required this.avatar,
    required this.color,
    this.size = 44,
    this.animate = true,
  });

  final int avatar;
  final Color color;
  final double size;
  final bool animate;

  @override
  State<AnimatedAvatar> createState() => _AnimatedAvatarState();
}

class _AnimatedAvatarState extends State<AnimatedAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 1800 + (widget.avatar % 4) * 250),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (widget.animate && !reduce) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = avatarIcons[widget.avatar % avatarIcons.length];
    final fg = readableOn(widget.color);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return Transform.rotate(
          angle: (v - 0.5) * 0.12,
          child: Transform.scale(scale: 1 + v * 0.06, child: child),
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
        child: Icon(icon, color: fg, size: widget.size * 0.58),
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 44});
  final Profile profile;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedAvatar(
        avatar: profile.avatar,
        color: profileColor(context, profile),
        size: size,
      );
}

IconData formIcon(MedForm f) {
  switch (f) {
    case MedForm.tablet:
      return Icons.medication_outlined;
    case MedForm.capsule:
      return Icons.medication;
    case MedForm.drops:
      return Icons.water_drop_outlined;
    case MedForm.puffs:
      return Icons.air;
    case MedForm.injection:
      return Icons.vaccines_outlined;
    case MedForm.syrup:
      return Icons.medication_liquid;
    case MedForm.cream:
      return Icons.sanitizer_outlined;
  }
}

/// Round pill icon, tinted with the pill colour if one is set.
class PillIcon extends StatelessWidget {
  const PillIcon({super.key, required this.medicine, this.size = 44});
  final Medicine medicine;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = medicine.pillColor != null
        ? Color(medicine.pillColor!)
        : scheme.primary.withValues(alpha: 0.14);
    final fg = medicine.pillColor != null ? readableOn(bg) : scheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(formIcon(medicine.form), color: fg, size: size * 0.55),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding, this.color});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Color.lerp(color, Theme.of(context).colorScheme.onSurface, 0.35),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// A tick that pops in when a dose is marked taken.
class PopTick extends StatelessWidget {
  const PopTick({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(
        scale: v,
        child: Transform.rotate(angle: (1 - v) * -math.pi / 4, child: child),
      ),
      child: Icon(Icons.check_circle_rounded,
          color: StatusColors.taken, size: size),
    );
  }
}

Future<int?> pickTime(BuildContext context, int minutes) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  );
  if (picked == null) return null;
  return picked.hour * 60 + picked.minute;
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial,
    {DateTime? first, DateTime? last}) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first ?? DateTime(2020),
    lastDate: last ?? DateTime(2100),
  );
}

Future<bool> confirm(BuildContext context, String title, String body,
    {String? ok}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false), child: Text(t('Cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(ok ?? t('Delete'))),
      ],
    ),
  );
  return r == true;
}
