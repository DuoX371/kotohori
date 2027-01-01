import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/dictionary/data/db.dart';
import 'package:kotohori/features/dictionary/data/dictionary_repo.dart';
import 'package:kotohori/features/dictionary/ui/installed_screen.dart';
import 'package:kotohori/features/dictionary/ui/providers.dart';
import 'package:kotohori/features/settings/settings_screen.dart';
import 'package:kotohori/features/update/update_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Check for updates" on both screens: the control itself says it's busy, then
/// one popup brings the result (two popups used to cut each other off).
void main() {
  Future<void> open(
    WidgetTester t,
    Widget screen, {
    Future<AppRelease?> Function()? check,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDb(NativeDatabase.memory());
    addTearDown(db.close);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          repoProvider.overrideWithValue(DictionaryRepo(db, mediaRoot: '')),
          appVersionProvider.overrideWithValue(const AsyncData('0.2.8')),
          updateCheckProvider.overrideWithValue(check ?? () async => null),
          installedProvider.overrideWithValue(
            const AsyncData([
              Dictionary(
                id: 1,
                title: 'JPDB',
                revision: '1',
                format: 3,
                isUpdatable: false,
                stylesCss: '',
                enabled: true,
                priority: 0,
              ),
            ]),
          ),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Check for updates'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.text('Check for updates'));
    await t.pumpAndSettle();
  }

  Future<void> pressAndExpect(WidgetTester t, String result) async {
    await t.tap(find.text('Check for updates'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Checking…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Checking…'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining(result), findsOneWidget);
  }

  testWidgets('dictionaries: up to date', (t) async {
    await open(t, const InstalledScreen());
    await pressAndExpect(t, 'All dictionaries are up to date.');
    // Again while the result still shows: it makes room for the new one.
    await pressAndExpect(t, 'All dictionaries are up to date.');
  });

  testWidgets('app: latest version', (t) async {
    await open(t, const SettingsScreen());
    await pressAndExpect(t, "You're on the latest version");
  });

  testWidgets('app: newer version', (t) async {
    await open(
      t,
      const SettingsScreen(),
      check: () async => (version: '9.0.0', url: 'u'),
    );
    await pressAndExpect(t, 'Kotohori 9.0.0 is available');
  });

  testWidgets('app: offline', (t) async {
    await open(
      t,
      const SettingsScreen(),
      check: () async => throw Exception('offline'),
    );
    await pressAndExpect(t, "Couldn't check for updates");
  });
}
