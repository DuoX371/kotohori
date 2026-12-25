import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dictionary/ui/providers.dart' show prefsProvider;
import '../player/player_controller.dart' show ResumePoint;
import '../subtitles/auto_sync.dart';

/// A video played: where it stopped, its subtitles and their sync.
class LastSession {
  const LastSession({
    required this.videoUri,
    required this.videoName,
    this.subsUri,
    this.subsName,
    this.position = Duration.zero,
    this.offset = Duration.zero,
    this.subtitlesOn = true,
    this.sync = const [],
  });

  final String videoUri;
  final String videoName;
  final String? subsUri;
  final String? subsName;
  final Duration position;
  final Duration offset;
  final bool subtitlesOn;

  /// Auto-sync result for these subtitles.
  final List<SyncSegment> sync;

  ResumePoint get resumePoint => (
    position: position,
    offset: offset,
    subtitlesOn: subtitlesOn,
    sync: sync,
  );

  LastSession withResumePoint(ResumePoint p) => LastSession(
    videoUri: videoUri,
    videoName: videoName,
    subsUri: subsUri,
    subsName: subsName,
    position: p.position,
    offset: p.offset,
    subtitlesOn: p.subtitlesOn,
    sync: p.sync,
  );

  Map<String, Object?> toJson() => {
    'videoUri': videoUri,
    'videoName': videoName,
    'subsUri': subsUri,
    'subsName': subsName,
    'positionMs': position.inMilliseconds,
    'offsetMs': offset.inMilliseconds,
    'subtitlesOn': subtitlesOn,
    'sync': [for (final s in sync) s.toJson()],
  };

  static LastSession? fromJson(Map<String, Object?> j) {
    final uri = j['videoUri'], name = j['videoName'];
    if (uri is! String || name is! String) return null;
    return LastSession(
      videoUri: uri,
      videoName: name,
      subsUri: j['subsUri'] as String?,
      subsName: j['subsName'] as String?,
      position: Duration(milliseconds: (j['positionMs'] as num?)?.toInt() ?? 0),
      offset: Duration(milliseconds: (j['offsetMs'] as num?)?.toInt() ?? 0),
      subtitlesOn: j['subtitlesOn'] as bool? ?? true,
      sync: [
        for (final s in j['sync'] as List<dynamic>? ?? const [])
          if (s is List && s.length == 2) SyncSegment.fromJson(s),
      ],
    );
  }
}

class LastSessionNotifier extends Notifier<LastSession?> {
  static const _key = 'session.last';

  @override
  LastSession? build() {
    try {
      final raw = ref.watch(prefsProvider).getString(_key);
      return raw == null
          ? null
          : LastSession.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      return null;
    }
  }

  Future<void> saveResumePoint(ResumePoint p) async {
    final s = state;
    if (s != null) await save(s.withResumePoint(p));
  }

  Future<void> save(LastSession s) async {
    state = s;
    await ref.read(prefsProvider).setString(_key, jsonEncode(s.toJson()));
    await ref.read(playHistoryProvider.notifier).add(s);
  }

  Future<void> clear() async {
    state = null;
    await ref.read(prefsProvider).remove(_key);
    await ref.read(playHistoryProvider.notifier).clear();
  }
}

class PlayHistoryNotifier extends Notifier<List<LastSession>> {
  static const _key = 'session.history';
  static const max = 10;

  @override
  List<LastSession> build() {
    try {
      final raw = ref.watch(prefsProvider).getString(_key);
      if (raw == null) return [?ref.read(lastSessionProvider)];
      return [
        for (final j in jsonDecode(raw) as List<dynamic>)
          if (j is Map<String, Object?>) ?LastSession.fromJson(j),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> add(LastSession s) => _set(
    [s, ...state.where((e) => e.videoUri != s.videoUri)].take(max).toList(),
  );

  /// Where a video in the history stopped; null if it isn't there. Subtitle
  /// timing only fits the subtitles it was made for, so others start fresh.
  ResumePoint? resumePointFor(String videoUri, {String? subsUri}) {
    final s = state.where((e) => e.videoUri == videoUri).firstOrNull;
    if (s == null || s.subsUri == subsUri) return s?.resumePoint;
    return (
      position: s.position,
      offset: Duration.zero,
      subtitlesOn: true,
      sync: const [],
    );
  }

  Future<void> remove(String videoUri) =>
      _set(state.where((e) => e.videoUri != videoUri).toList());

  Future<void> insert(int index, LastSession s) =>
      _set([...state]..insert(index.clamp(0, state.length), s));

  Future<void> clear() => _set(const []);

  Future<void> _set(List<LastSession> list) async {
    state = list;
    await ref
        .read(prefsProvider)
        .setString(_key, jsonEncode([for (final e in list) e.toJson()]));
  }
}

final playHistoryProvider =
    NotifierProvider<PlayHistoryNotifier, List<LastSession>>(
      PlayHistoryNotifier.new,
    );

final lastSessionProvider = NotifierProvider<LastSessionNotifier, LastSession?>(
  LastSessionNotifier.new,
);
