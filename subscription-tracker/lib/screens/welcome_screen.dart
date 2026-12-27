import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../graph.dart';
import '../icons.dart';
import '../native.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

/// First run: what the app is, a taste of the maths, then your name and look.
class WelcomeScreen extends StatefulWidget {
  final int page;
  const WelcomeScreen({super.key, this.page = 0});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with TickerProviderStateMixin {
  late final _pages = PageController(initialPage: widget.page);
  late final _drift = AnimationController(vsync: this, duration: const Duration(seconds: 16));
  late final _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final _name = TextEditingController(text: store.name);
  late int _page = widget.page;
  double _spend = 649;

  bool get _inr => store.symbol == '₹';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) {
      _drift.stop();
      _grow.value = 1;
    } else {
      if (!_drift.isAnimating) _drift.repeat();
      if (_grow.value == 0) _grow.forward();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _drift.dispose();
    _grow.dispose();
    _name.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(
      duration: Duration(milliseconds: still(context) ? 1 : 520), curve: Curves.easeInOutCubic);

  void _finish() {
    store.name = _name.text.trim();
    store.welcomed = true;
    store.changed();
  }

  Future<void> _restore() async {
    final text = await Native.pickText();
    if (text == null || !mounted) return;
    try {
      await store.restore(text);
      store.welcomed = true;
      store.changed();
    } on FormatException catch (e) {
      if (mounted) toast(context, '${e.message}. Nothing was changed');
    }
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final mood = moodById(store.look);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: lightBars,
          child: Scaffold(
            backgroundColor: mood.top,
            body: DefaultTextStyle.merge(
              style: const TextStyle(color: Pal.white),
              child: Stack(fit: StackFit.expand, children: [
                AnimatedBuilder(
                    animation: _drift,
                    builder: (_, __) => CustomPaint(painter: SkyPainter(mood, t: _drift.value))),
                PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [_hello(mood), _taste(mood), _you(mood)],
                ),
                if (_page > 0)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 12,
                    left: 16,
                    child: RoundBtn(
                        Ph.arrowLeft,
                        'Back',
                        () => _pages.previousPage(
                            duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic),
                        onSky: true),
                  ),
              ]),
            ),
          ),
        );
      });

  /// Content that fills the page but can scroll on a small phone.
  Widget _fill({required Widget top, required List<Widget> bottom}) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: top),
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 20 + MediaQuery.paddingOf(context).bottom),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: bottom),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _headline(String t) => Text(t,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.12),
      style: const TextStyle(fontSize: 42, height: 1.06, fontWeight: FontWeight.w600, letterSpacing: -1.9));

  Widget _body(String t) => Text(t,
      style: TextStyle(fontSize: 17, height: 1.45, color: Pal.white.withValues(alpha: 0.86)));

  Widget _hello(Mood mood) => Stack(fit: StackFit.expand, children: [
        // The bands own the lower half; the words sit in the calm dark above.
        Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: 0.62,
            widthFactor: 1,
            child: AnimatedBuilder(
              animation: Listenable.merge([_drift, _grow]),
              builder: (_, __) => CustomPaint(
                  painter: BandsPainter(mood,
                      t: _drift.value, grow: Curves.easeOutCubic.transform(_grow.value))),
            ),
          ),
        ),
        _fill(
          top: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _headline('See what your subscriptions really cost'),
                const SizedBox(height: 16),
                _body('Know what leaves your account next, and what it all adds up to in 20 years.'),
              ]),
            ),
          ),
          bottom: [
            Cta('Get started', onTap: _next, onSky: true),
            const SizedBox(height: 12),
            Ghost('Restore a backup', onTap: _restore, onSky: true),
          ],
        ),
      ]);

  Widget _taste(Mood mood) {
    final lo = _inr ? 99.0 : 5.0, hi = _inr ? 4999.0 : 150.0;
    final spend = _spend.clamp(lo, hi).toDouble();
    final s = Sub(id: 'x', name: '', amount: spend, nextDue: today, color: 0);
    final p = project([s], today);
    final goal = store.goalText(p.total.last);
    return _fill(
      top: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 84, 24, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _body('Spend ${money(spend, store.symbol)} a month, and in 20 years you have paid'),
            const SizedBox(height: 10),
            Rolling(p.total.last, store.big, size: 68, color: Pal.white),
            const SizedBox(height: 10),
            Text(goal == null ? 'Slide to try another amount.' : 'Enough for a $goal.',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const Spacer(),
            SizedBox(
              height: 260,
              width: double.infinity,
              child: CustomPaint(painter: _Rise(math.sqrt(spend / hi), mood)),
            ),
          ]),
        ),
      ),
      bottom: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Pal.white,
            inactiveTrackColor: Pal.white.withValues(alpha: 0.25),
            thumbColor: Pal.white,
            overlayColor: Pal.white.withValues(alpha: 0.12),
          ),
          child: Slider(
            value: spend,
            min: lo,
            max: hi,
            divisions: _inr ? 98 : 145,
            semanticFormatterCallback: (v) => '${money(v, store.symbol)} a month',
            onChanged: (v) {
              if (v != _spend) HapticFeedback.selectionClick();
              setState(() => _spend = v);
            },
          ),
        ),
        const SizedBox(height: 16),
        Cta('Continue', onTap: _next, onSky: true),
      ],
    );
  }

  Widget _you(Mood mood) => _fill(
        top: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 84, 24, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _headline('Make it yours'),
              const SizedBox(height: 28),
              _q('What should we call you?'),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                maxLength: 20,
                cursorColor: Pal.white,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Pal.white),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Your first name (optional)',
                  hintStyle: TextStyle(color: Pal.white.withValues(alpha: 0.7)),
                  fillColor: Pal.ink0.withValues(alpha: 0.28),
                  enabledBorder: _line(0.25, 1),
                  focusedBorder: _line(1, 2),
                ),
              ),
              const SizedBox(height: 26),
              _q('Your currency'),
              Pick<String>(
                onSky: true,
                options: const [('₹', '₹ Rupee'), (r'$', r'$ Dollar'), ('€', '€ Euro'), ('£', '£ Pound')],
                selected: (s) => s == store.symbol,
                onTap: store.setSymbol,
              ),
              const SizedBox(height: 26),
              _q('Pick a sky'),
              const MoodPicker(onSky: true),
            ]),
          ),
        ),
        bottom: [Cta('Open the app', onTap: _finish, onSky: true)],
      );

  OutlineInputBorder _line(double a, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(rField),
      borderSide: BorderSide(color: Pal.white.withValues(alpha: a), width: w));

  Widget _q(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      );
}

/// One rising wedge that follows the slider.
class _Rise extends CustomPainter {
  final double v;
  final Mood m;
  _Rise(this.v, this.m);
  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * (1 - (0.12 + 0.86 * v));
    const n = 20;
    final w = size.width / n;
    for (var i = 0; i < n; i++) {
      final h = (size.height - top) * (i + 1) / n;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(i * w, size.height - h, w - 4, h), const Radius.circular(5)),
          Paint()..color = Color.lerp(Pal.white.withValues(alpha: 0.3), Pal.white, i / (n - 1))!);
    }
  }

  @override
  bool shouldRepaint(_Rise o) => o.v != v || o.m.id != m.id;
}

/// The four gradient skies, each shown as itself.
class MoodPicker extends StatelessWidget {
  final bool onSky;
  const MoodPicker({super.key, this.onSky = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(children: [
      for (final m in moods) ...[
        if (m != moods.first) const SizedBox(width: 10),
        Expanded(
          child: Press(
            label: '${m.name} sky',
            selected: m.id == store.look,
            onTap: () {
              HapticFeedback.selectionClick();
              store.look = m.id;
              store.changed();
            },
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 92,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                      width: 2.5,
                      color: m.id == store.look
                          ? (onSky ? Pal.white : p.ink)
                          : Colors.transparent),
                ),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CustomPaint(size: Size.infinite, painter: SkyPainter(m))),
              ),
              const SizedBox(height: 7),
              Text(m.name,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500, color: onSky ? Pal.white : p.ink)),
            ]),
          ),
        ),
      ],
    ]);
  }
}
