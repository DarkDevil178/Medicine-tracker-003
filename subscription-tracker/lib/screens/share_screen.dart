import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../engine.dart';
import '../store.dart';
import '../strata.dart';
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
  bool _names = true;
  bool _busy = false;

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
    final pr = widget.projection;
    final p = Pal.of(context);
    final y = widget.year;
    final layers = foldLayers([
      for (final l in pr.layers) Layer(l.sub, l.cum.sublist(0, y + 1)),
    ]);
    final goal = store.goalText(pr.total[y]);
    return Scaffold(
      appBar: AppBar(title: const Text('Share your total')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: RepaintBoundary(
            key: _key,
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                color: p.dark ? p.surface : p.page,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('My subscriptions cost ${store.big(pr.layers.fold<double>(0, (t, l) => t + l.sub.perMonth))} a month.',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      Text(y == 1 ? 'In 1 year that is' : 'In $y years that is',
                          style: TextStyle(fontSize: 15, color: p.mute)),
                      BigFigure(store.big(pr.total[y]), size: 50),
                      if (goal != null)
                        Text('Enough for a $goal',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      if (_names) ...[
                        const SizedBox(height: 14),
                        Wrap(spacing: 14, runSpacing: 6, children: [
                          for (final l in layers.take(4))
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                      color: p.sub(l.sub?.color),
                                      borderRadius: BorderRadius.circular(3))),
                              const SizedBox(width: 6),
                              Text(l.sub?.name ?? 'Everything else',
                                  style: const TextStyle(fontSize: 13)),
                            ]),
                        ]),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: StrataPainter(
                          p: p, layers: layers, symbol: store.symbol, //
                          startYear: pr.start.year, max: pr.total[y], axes: false),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show the names', style: TextStyle(fontWeight: FontWeight.w600)),
          value: _names,
          onChanged: (v) => setState(() => _names = v),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
            onPressed: _busy ? null : _share,
            icon: const Icon(Icons.ios_share_rounded),
            label: const Text('Share picture')),
      ]),
    );
  }
}
