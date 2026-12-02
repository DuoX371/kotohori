import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/player/cue_list.dart';

void main() {
  test('minutes wrap at the hour', () {
    expect(formatDuration(const Duration(minutes: 59, seconds: 59)), '59:59');
    expect(formatDuration(const Duration(hours: 1)), '1:00:00');
    expect(
      formatDuration(const Duration(hours: 2, minutes: 5, seconds: 3)),
      '2:05:03',
    );
    expect(formatDuration(const Duration(seconds: -75)), '-01:15');
  });
}
