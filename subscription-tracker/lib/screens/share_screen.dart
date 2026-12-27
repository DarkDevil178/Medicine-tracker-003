import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine.dart';
import '../graph.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

/// Preview of the picture that gets shared.
class ShareScreen extends StatefulWidget {
  final Projection projection;
  final int year;
  const ShareScreen({super.key, required this.projection, required this.year});
  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _key = GlobalKey();
  bool _names = true, _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final box = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/my_subscriptions.png');
      await f.writeAsBytes(data!.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'image/png')]));
    } catch (_) {
      if (mounted) toast(context, 'Could not make the picture. Try again');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pr = widget.projection, y = widget.year;
    final p = Pal.of(context);
    final layers = foldLayers([for (final l in pr.layers) Layer(l.sub, l.cum.sublist(0, y + 1))]);
    final goal = store.goalText(pr.total[y]);
    final month = pr.layers.fold<double>(0, (t, l) => t + l.sub.perMonth);
    final soft = Pal.white.withValues(alpha: 0.88);
    return Scaffold(
      body: PlainPage(title: 'Share your total', leading: const BackBtn(), bottom: 32, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rCard),
            child: RepaintBoundary(
              key: _key,
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: MediaQuery.withNoTextScaling(
                  child: CustomPaint(
                    painter: SkyPainter(p.mood),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(26, 28, 26, 0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('My subscriptions cost ${store.big(month)} a month. In ${y == 1 ? '1 year' : '$y years'} that is',
                              style: TextStyle(fontSize: 17, height: 1.35, color: soft)),
                          const SizedBox(height: 8),
                          Figure(store.big(pr.total[y]), size: 60, color: Pal.white),
                          if (goal != null) ...[
                            const SizedBox(height: 8),
                            Text('Enough for a $goal.',
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w600, color: Pal.white)),
                          ],
                          if (_names) ...[
                            const SizedBox(height: 16),
                            Wrap(spacing: 16, runSpacing: 7, children: [
                              for (final l in layers.take(4))
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                          color: Pal.sub(l.sub?.color),
                                          borderRadius: BorderRadius.circular(4))),
                                  const SizedBox(width: 7),
                                  Text(l.sub?.name ?? 'Everything else',
                                      style: const TextStyle(fontSize: 14, color: Pal.white)),
                                ]),
                            ]),
                          ],
                        ]),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: StackPainter(
                              layers: layers, symbol: store.symbol, //
                              startYear: pr.start.year, max: pr.total[y], axes: false),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 16, 14),
          child: Row(children: [
            const Expanded(
                child: Text('Show the names',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500))),
            Switch(value: _names, onChanged: (v) => setState(() => _names = v)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Cta('Share picture', icon: Ph.export, onTap: _busy ? null : _share),
        ),
      ]),
    );
  }
}
