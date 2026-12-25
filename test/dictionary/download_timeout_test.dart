import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotohori/features/dictionary/ui/providers.dart';

void main() {
  // Without it, adding a card waits minutes for word audio on Wi-Fi that has
  // no internet.
  test('a connection that never opens is given up', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(dioProvider).options.connectTimeout,
      const Duration(seconds: 8),
    );
  });
}
