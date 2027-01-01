import 'dart:convert';

import '../../core/text_normalize.dart';
import '../../platform/anki_bridge.dart';
import 'anki_settings.dart';

/// Sentence HTML with the looked-up span in bold; line breaks become `<br>`.
String boldSentence(String text, int start, int length) {
  const esc = HtmlEscape(HtmlEscapeMode.element);
  String e(String s) => esc.convert(s).replaceAll('\n', '<br>');
  final s = start.clamp(0, text.length);
  final end = (start + length).clamp(s, text.length);
  if (end == s) return e(text);
  return '${e(text.substring(0, s))}<b>${e(text.substring(s, end))}</b>${e(text.substring(end))}';
}

/// The reverse of [boldSentence], for editing: plain text, the bold part and
/// where it starts.
({String text, String? bold, int start}) parseBoldSentence(String html) {
  String plain(String s) => s
      .replaceAll('<br>', '\n')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
  final m = RegExp('<b>(.*?)</b>', dotAll: true).firstMatch(html);
  if (m == null) return (text: plain(html), bold: null, start: 0);
  final before = plain(html.substring(0, m.start)), bold = plain(m[1]!);
  return (
    text: before + bold + plain(html.substring(m.end)),
    bold: bold.isEmpty ? null : bold,
    start: before.length,
  );
}

/// Where [bold] is in [text] after edits: (start, length) of the occurrence
/// nearest [near] (its old start); null if it's gone.
(int, int)? boldRange(String text, String? bold, int near) {
  if (bold == null || bold.isEmpty) return null;
  (int, int)? best;
  for (var i = text.indexOf(bold); i >= 0; i = text.indexOf(bold, i + 1)) {
    if (best == null || (i - near).abs() < (best.$1 - near).abs()) {
      best = (i, bold.length);
    }
  }
  return best;
}

/// "12:34" (or "1:02:03").
String clock(Duration at) {
  final h = at.inHours, m = at.inMinutes % 60, s = at.inSeconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${h > 0 ? '$h:${two(m)}' : two(m)}:${two(s)}';
}

/// Time range for the sentence-audio clip: the cue (shifted by the subtitle
/// offset) plus padding, never before 0.
(Duration, Duration) audioRange(
  Duration cueStart,
  Duration cueEnd,
  Duration offset,
  int padBeforeMs,
  int padAfterMs,
) {
  var start = cueStart + offset - Duration(milliseconds: padBeforeMs);
  if (start < Duration.zero) start = Duration.zero;
  final end = cueEnd + offset + Duration(milliseconds: padAfterMs);
  return (start, end);
}

/// Guesses what each note-type field should hold from its name.
/// Users can change every guess in Settings → Anki.
Map<String, CardSource> guessFieldMap(List<String> fields) => {
  for (final f in fields) f: _guess(f.toLowerCase()),
};

CardSource _guess(String f) {
  bool has(List<String> words) => words.any(f.contains);
  if (has(['audio', 'sound', '音声'])) {
    return has(['sent', '例文', '文']) ? CardSource.audio : CardSource.wordAudio;
  }
  if (has(['image', 'picture', 'screenshot', 'pic', 'photo', '画像'])) {
    return CardSource.image;
  }
  if (has(['sent', '例文', '文章'])) {
    return has(['furigana', 'reading', 'kana'])
        ? CardSource.none
        : CardSource.sentence;
  }
  if (has(['reading', 'kana', 'furigana', 'pronunciation', '読み'])) {
    return CardSource.reading;
  }
  if (has(['definition', 'meaning', 'gloss', 'english', 'back', '意味'])) {
    return CardSource.definition;
  }
  if (has(['word', 'expression', 'vocab', 'term', 'kanji', 'front', '単語'])) {
    return CardSource.word;
  }
  if (has(['source', '出典'])) return CardSource.source;
  return CardSource.none;
}

/// [word] with [reading] as furigana over its kanji (or letters, like CM):
/// 食べる → `<ruby>食<rt>た</rt></ruby>べる`. Kana-only words stay as they are.
String furiganaHtml(String word, String reading) {
  const esc = HtmlEscape(HtmlEscapeMode.element);
  String ruby(String s, String kana) =>
      '<ruby>${esc.convert(s)}<rt>${esc.convert(kana)}</rt></ruby>';
  final kanaOnly = RegExp(r'^[ぁ-ヿ]*$');
  final hira = katakanaToHiragana(reading);
  if (reading.isEmpty ||
      kanaOnly.hasMatch(word) ||
      hira == katakanaToHiragana(word)) {
    return esc.convert(word);
  }
  // The word's own kana are found again in the reading; what is between them
  // belongs to the kanji.
  final runs = [
    for (final m in RegExp('[ぁ-ヿ]+|[^ぁ-ヿ]+').allMatches(word)) m[0]!,
  ];
  List<String?>? split(String kanji) => RegExp(
    '^${runs.map((s) => '(${kanaOnly.hasMatch(s) ? katakanaToHiragana(s) : kanji})').join()}\$',
  ).firstMatch(hira)?.groups([for (var i = 1; i <= runs.length; i++) i]);
  final parts = split('.+?');
  // Shortest and longest match differ: more than one way to split it, e.g.
  // 物の怪 (もののけ). Over the whole word is better than a wrong guess.
  if (parts == null || parts.join(' ') != split('.+')!.join(' ')) {
    return ruby(word, reading);
  }
  final out = StringBuffer();
  var at = 0;
  for (final (i, s) in runs.indexed) {
    final end = at + parts[i]!.length;
    out.write(
      kanaOnly.hasMatch(s)
          ? esc.convert(s)
          : ruby(s, reading.substring(at, end)),
    );
    at = end;
  }
  return out.toString();
}

/// Values for one note, in the note type's field order. Fields mapped to a
/// source with no value (e.g. audio turned off) are left empty. The reading is
/// the word with furigana in Kotohori's own note types and in any field named
/// so; other note types get plain kana.
List<String> noteFields(
  AnkiModel model,
  Map<String, CardSource> fieldMap,
  Map<CardSource, String> values,
) => [
  for (final f in model.fields)
    fieldMap[f] == CardSource.reading &&
            (model.name.startsWith('Kotohori ') ||
                f.toLowerCase().contains('furigana'))
        ? furiganaHtml(
            values[CardSource.word] ?? '',
            values[CardSource.reading] ?? '',
          )
        : values[fieldMap[f] ?? CardSource.none] ?? '',
];

/// Escapes text for Anki's search syntax inside double quotes (duplicate check).
String ankiSearchEscape(String s) =>
    s.replaceAllMapped(RegExp(r'["*_\\:]'), (m) => '\\${m[0]}');
