import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/dictionary/data/db.dart';
import 'package:kotohori/features/dictionary/ui/providers.dart';
import 'package:kotohori/features/notices/notices.dart';
import 'package:kotohori/features/update/update_check.dart';
import 'package:kotohori/platform/anki_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dictionary/update_checker_test.dart' show FakeAdapter;

const jitendex = Dictionary(
  id: 1,
  title: 'Jitendex',
  revision: '1',
  format: 3,
  isUpdatable: false,
  stylesCss: '',
  enabled: true,
  priority: 0,
);

void main() {
  Future<ProviderContainer> container({
    List<Dictionary> dicts = const [],
    AnkiStatus anki = const AnkiStatus(installed: true, permission: false),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        installedProvider.overrideWithValue(AsyncData(dicts)),
        ankiStatusProvider.overrideWithValue(AsyncData(anki)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  List<NoticeKind> kinds(ProviderContainer c) => [
    for (final n in c.read(noticesProvider)) n.kind,
  ];

  test('new install: dictionary and AnkiDroid permission', () async {
    final c = await container();
    expect(kinds(c), [NoticeKind.dictionary, NoticeKind.ankiPermission]);
  });

  test('permission granted but nothing chosen: set up', () async {
    final c = await container(
      dicts: [jitendex],
      anki: const AnkiStatus(installed: true, permission: true),
    );
    expect(kinds(c), [NoticeKind.ankiSetup]);
  });

  test('no AnkiDroid: suggest it, dismissible', () async {
    final c = await container(
      dicts: [jitendex],
      anki: const AnkiStatus(installed: false, permission: false),
    );
    expect(kinds(c), [NoticeKind.ankiMissing]);
    await c.read(dismissedNoticesProvider.notifier).dismiss('ankiMissing');
    expect(kinds(c), isEmpty);
  });

  test('update shows until "Later" for that version', () async {
    final c = await container(
      dicts: [jitendex],
      anki: const AnkiStatus(installed: false, permission: false),
    );
    await c.read(dismissedNoticesProvider.notifier).dismiss('ankiMissing');
    c.read(availableUpdateProvider.notifier).set((version: '0.2.0', url: 'u'));
    expect(kinds(c), [NoticeKind.update]);
    await c.read(dismissedNoticesProvider.notifier).dismiss('update:0.2.0');
    expect(kinds(c), isEmpty);
  });

  group('dictionary updates', () {
    const index = 'https://example.test/index.json';
    const old = Dictionary(
      id: 1,
      title: 'Jitendex [2026-10-03]',
      revision: '2026.10.03.0',
      format: 3,
      isUpdatable: true,
      indexUrl: index,
      downloadUrl: 'https://example.test/jitendex.zip',
      stylesCss: '',
      enabled: true,
      priority: 0,
    );
    late StreamController<List<Dictionary>> dicts;
    late ProviderContainer c;

    /// An app start with [old] installed; [latest] null: offline.
    Future<void> start(String? latest) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      dicts = StreamController()..add([old]);
      addTearDown(dicts.close);
      c = ProviderContainer(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          installedProvider.overrideWith((_) => dicts.stream),
          dioProvider.overrideWithValue(
            Dio()
              ..httpClientAdapter = FakeAdapter({
                if (latest != null) index: jsonEncode({'revision': latest}),
              }),
          ),
          ankiStatusProvider.overrideWithValue(
            const AsyncData(AnkiStatus(installed: false, permission: false)),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c.read(dismissedNoticesProvider.notifier).dismiss('ankiMissing');
      c.listen(noticesProvider, (_, _) {});
      await c.read(dictionaryUpdatesProvider.future);
    }

    test('shown after a start that finds one, gone once installed', () async {
      await start('2026.11.23.0');
      expect(kinds(c), [NoticeKind.dictionaryUpdate]);
      expect(
        c.read(noticesProvider).single.body,
        contains('Jitendex [2026-10-03]'),
      );

      dicts.add([old.copyWith(id: 2, revision: '2026.11.23.0')]);
      await pumpEventQueue();
      expect(kinds(c), isEmpty);
    });

    test('"Later" hides that version', () async {
      await start('2026.11.23.0');
      await c
          .read(dismissedNoticesProvider.notifier)
          .dismiss(c.read(noticesProvider).single.dismissKey!);
      expect(kinds(c), isEmpty);
    });

    test('quiet when up to date or offline', () async {
      await start('2026.10.03.0');
      expect(kinds(c), isEmpty);
      await start(null);
      expect(kinds(c), isEmpty);
    });
  });
}
