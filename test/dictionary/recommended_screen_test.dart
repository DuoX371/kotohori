import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/dictionary/catalog/catalog.dart';
import 'package:kotohori/features/dictionary/data/db.dart';
import 'package:kotohori/features/dictionary/ui/providers.dart';
import 'package:kotohori/features/dictionary/ui/recommended_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('still says Installed after an update changed the title', (
    t,
  ) async {
    const url = 'https://example.test/jitendex.zip';
    SharedPreferences.setMockInitialValues({
      'catalogInstall.jitendex': 'Jitendex.org [2026-10-03]',
    });
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          catalogProvider.overrideWithValue(
            AsyncData((
              Catalog(1, [
                CatalogGroup('term', [
                  for (final (id, u) in [
                    ('jitendex', url),
                    ('other', 'https://example.test/other.zip'),
                  ])
                    CatalogItem(
                      id: id,
                      name: id,
                      description: '',
                      homepage: null,
                      downloadUrl: u,
                    ),
                ]),
              ]),
              fromFallback: true,
            )),
          ),
          installedProvider.overrideWithValue(
            const AsyncData([
              Dictionary(
                id: 2,
                title: 'Jitendex.org [2026-11-23]',
                revision: '2026.11.23.0',
                format: 3,
                isUpdatable: true,
                downloadUrl: url,
                stylesCss: '',
                enabled: true,
                priority: 0,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(home: RecommendedScreen()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Installed'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget); // the other one
  });
}
