import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/player/player_options_sheet.dart';
import 'package:kotohori/platform/media_tools.dart';
import 'package:media_kit/media_kit.dart' show AudioTrack;

void main() {
  const tracks = [AudioTrack('1', 'Dub', 'eng'), AudioTrack('2', null, 'jpn')];

  Future<List<AudioTrack>> pump(WidgetTester t, AudioTrackRef? playing) async {
    final picked = <AudioTrack>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AudioTile(
            tracks: tracks,
            playing: Future.value(playing),
            onPick: picked.add,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return picked;
  }

  testWidgets('shows the track that is playing', (t) async {
    await pump(t, (index: 1, count: 2, language: 'jpn'));
    expect(find.text('Japanese').hitTestable(), findsOneWidget);
    expect(find.text('English (Dub)').hitTestable(), findsNothing);
  });

  // A format the player can't decode: no track plays, another can be chosen.
  testWidgets('a track can be picked when none is playing', (t) async {
    final picked = await pump(t, null);
    await t.tap(find.text('Choose'));
    await t.pumpAndSettle();
    await t.tap(find.text('Japanese').last);
    await t.pumpAndSettle();
    expect(picked, [tracks[1]]);
  });
}
