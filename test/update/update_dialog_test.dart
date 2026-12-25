import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/update/update_snack.dart';

void main() {
  testWidgets('the update popup names the version; Cancel just closes it', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showUpdateDialog(context, (
              version: '0.2.0',
              url: 'https://example.com/release',
            )),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Kotohori 0.2.0 is available'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Kotohori 0.2.0 is available'), findsNothing);
  });

  for (final screenReader in [false, true]) {
    testWidgets(
      'the update message ${screenReader ? 'stays for a screen reader' : 'goes away by itself'}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(accessibleNavigation: screenReader),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showUpdateSnack(context, (
                    version: '0.2.0',
                    url: 'https://example.com/release',
                  )),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Download'), findsOneWidget);
        await tester.pump(const Duration(seconds: 11));
        await tester.pumpAndSettle();
        expect(
          find.text('Download'),
          screenReader ? findsOneWidget : findsNothing,
        );
      },
    );
  }
}
