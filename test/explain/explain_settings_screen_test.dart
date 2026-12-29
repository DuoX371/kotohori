import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/dictionary/ui/providers.dart'
    show prefsProvider;
import 'package:kotohori/features/explain/explain_settings.dart';
import 'package:kotohori/features/explain/explain_settings_screen.dart';
import 'package:kotohori/features/explain/gemini_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoKey implements KeyStore {
  @override
  Future<String> read() async => '';
  @override
  Future<void> write(String key) async {}
}

void main() {
  testWidgets('the page shows one model; the list has them all, in groups', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 1400); // a narrow phone
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          keyStoreProvider.overrideWithValue(_NoKey()),
        ],
        child: const MaterialApp(home: ExplainSettingsScreen()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Gemini Carbon'), findsNothing);

    await t.tap(find.text('Auto'));
    await t.pumpAndSettle();
    expect(find.text('Recommended'), findsOneWidget);
    double y(String text) => t.getTopLeft(find.text(text).last).dy;
    for (final m in geminiModels) {
      expect(
        y(m.label) > y('Needs a paid key'),
        m.paid,
        reason: '${m.label} is in the wrong group',
      );
    }

    await t.tap(find.text('Gemini Carbon'));
    await t.pumpAndSettle();
    expect(find.text('Recommended'), findsNothing, reason: 'the list closed');
    expect(find.text('Gemini Carbon'), findsOneWidget);
    expect(find.textContaining('Needs a paid key'), findsOneWidget);
    expect(prefs.getString('explain.geminiModel'), 'gemini-4-carbon');
  });
}
