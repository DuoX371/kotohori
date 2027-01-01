import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/app/popup.dart';
import 'package:kotohori/app/theme.dart';

void main() {
  const frame = Duration(milliseconds: 16);
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final navigator = GlobalKey<NavigatorState>();

  Future<void> start(WidgetTester t) => t.pumpWidget(
    MaterialApp(
      scaffoldMessengerKey: messenger,
      navigatorKey: navigator,
      theme: buildTheme(Brightness.dark),
      home: const Scaffold(),
    ),
  );

  /// How visible the popup's text is: 0 gone, 1 fully there.
  double visible() {
    var most = 0.0;
    for (final e in find.textContaining('popup').evaluate()) {
      var opacity = 1.0;
      e.visitAncestorElements((a) {
        if (a.widget case FadeTransition(opacity: final o)) opacity *= o.value;
        return true;
      });
      most = max(most, opacity);
    }
    return most;
  }

  /// [visible] on every frame of [time].
  Future<List<double>> watch(WidgetTester t, Duration time) async {
    final seen = [visible()];
    for (var at = Duration.zero; at < time; at += frame) {
      await t.pump(frame);
      seen.add(visible());
    }
    return seen;
  }

  double biggestJump(List<double> seen) =>
      [for (var i = 1; i < seen.length; i++) (seen[i] - seen[i - 1]).abs()]
          .reduce(max);

  testWidgets('comes and goes gradually', (t) async {
    await start(t);
    messenger.currentState!.say('popup');
    final seen = await watch(t, const Duration(seconds: 6));
    expect(seen.reduce(max), 1);
    expect(seen.last, 0);
    expect(biggestJump(seen), lessThan(0.2));
  });

  testWidgets('comes gradually while a page closes', (t) async {
    await start(t);
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await t.pumpAndSettle();
    messenger.currentState!.say('popup');
    navigator.currentState!.pop();
    final seen = await watch(t, const Duration(seconds: 2));
    expect(seen.last, 1);
    expect(biggestJump(seen), lessThan(0.2));
  });

  testWidgets('a new message replaces the one before', (t) async {
    await start(t);
    messenger.currentState!
      ..say('popup 1')
      ..say('popup 2')
      ..say('popup 3');
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('popup 3'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('progress stays put while its text changes', (t) async {
    await start(t);
    final p = messenger.currentState!.progress('popup 1 of 5');
    final seen = <double>[];
    for (var i = 2; i <= 5; i++) {
      seen.addAll(await watch(t, const Duration(milliseconds: 300)));
      p.update('popup $i of 5');
    }
    p.done('popup done');
    seen.addAll(await watch(t, const Duration(seconds: 1)));
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
    }
    expect(find.text('popup done'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('the result still shows if progress was swiped away', (t) async {
    await start(t);
    final p = messenger.currentState!.progress('popup 1 of 2');
    await t.pumpAndSettle();
    messenger.currentState!.removeCurrentSnackBar();
    await t.pumpAndSettle();
    p.update('popup 2 of 2');
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    p.done('popup done');
    await t.pumpAndSettle();
    expect(find.text('popup done'), findsOneWidget);
  });
}
