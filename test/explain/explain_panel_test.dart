import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/explain/explain_request.dart';
import 'package:kotohori/features/explain/explain_session.dart';
import 'package:kotohori/features/explain/gemini_client.dart';
import 'package:kotohori/features/player/explain_panel.dart';
import 'package:kotohori/features/subtitles/cue.dart';

void main() {
  Future<void> pump(WidgetTester tester, ValueChanged<bool>? onParagraph) {
    final session = ExplainSession((_) => Stream.value('## Translation\nHi.'));
    addTearDown(session.dispose);
    const line = Cue(0, Duration.zero, Duration.zero, '猫だ。');
    session.start(
      const ExplainRequest(
        title: '本',
        lines: [line],
        targets: [line],
        model: 'm',
        source: ExplainSource.book,
      ),
    );
    return tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320, // a narrow phone
          child: ExplainPanel(
            session,
            onClose: () {},
            onOpenSettings: () {},
            onParagraph: onParagraph,
          ),
        ),
      ),
    );
  }

  testWidgets('the switch asks for the other one, not the one shown', (
    tester,
  ) async {
    final asked = <bool>[];
    await pump(tester, asked.add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sentence'));
    expect(asked, isEmpty);
    await tester.tap(find.text('Paragraph'));
    expect(asked, [true]);
  });

  testWidgets('says which model answered when the chosen one could not', (
    tester,
  ) async {
    final session = ExplainSession((r) async* {
      if (r.model == 'gemini-helium') {
        throw const ExplainException(ExplainError.limit);
      }
      yield 'Hi.';
    });
    addTearDown(session.dispose);
    session.start(
      const ExplainRequest(
        title: '本',
        lines: [],
        targets: [],
        model: 'gemini-helium',
        backups: ['gemini-3.8-flash'],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ExplainPanel(session, onClose: () {}, onOpenSettings: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Gemini Helium reached its limit, so Gemini 3.8 Flash is answering.',
      ),
      findsOneWidget,
    );
    expect(find.text('Gemini 3.8 Flash'), findsOneWidget);
  });

  testWidgets('no switch without a paragraph to switch to', (tester) async {
    await pump(tester, null);
    await tester.pumpAndSettle();
    expect(find.text('猫だ。'), findsOneWidget);
    expect(find.text('Paragraph'), findsNothing);
  });
}
