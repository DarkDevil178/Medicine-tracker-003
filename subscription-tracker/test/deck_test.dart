import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/deck.dart';
import 'package:subscription_tracker/engine.dart';
import 'package:subscription_tracker/store.dart';

void main() {
  testWidgets('swipe down sends the front card back, up brings it forward', (tester) async {
    clock = () => DateTime(2026, 12, 27, 8);
    store = Store(null);
    final subs = [
      for (final n in ['A', 'B', 'C']) Sub(id: n, name: n, amount: 100, nextDue: day(2027, 1, 5)),
    ];
    final opened = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          Deck(
              subs: subs,
              cardHeight: 196,
              face: (s) => ColoredBox(color: Colors.white, child: Text(s.name)),
              onOpen: (s) => opened.add(s.name)),
        ]),
      ),
    ));
    String front() {
      final names = ['A', 'B', 'C'];
      names.sort((a, b) =>
          tester.getTopLeft(find.text(b)).dy.compareTo(tester.getTopLeft(find.text(a)).dy));
      return names.join();
    }

    Future<void> swipe(String n, double dy) async {
      await tester.drag(find.text(n), Offset(0, dy), warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    expect(front(), 'ABC');
    await swipe('A', 160);
    expect(front(), 'BCA');
    await swipe('B', 160);
    expect(front(), 'CAB');
    await swipe('C', -120);
    expect(front(), 'BCA');
    await swipe('B', 40); // too short, so it returns
    expect(front(), 'BCA');
    await tester.tap(find.text('B'));
    expect(opened, ['B']);
  });
}
