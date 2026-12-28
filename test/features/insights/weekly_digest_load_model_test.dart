import 'package:flutter_test/flutter_test.dart';

import '../../helpers/weekly_digest_fakes.dart';

/// The startup path (`loadModel: false`) may reuse a model that is already
/// in memory but must never load one just for the digest.
void main() {
  final launch = DateTime(2026, 12, 28, 9);

  test(
    'loadModel: false with the model not in memory leaves it alone',
    () async {
      final writer = FakeDigestWriter(loaded: false);
      final cache = InMemoryDigestCache();
      final useCase = digestUseCase(
        now: () => launch,
        writer: writer,
        cache: cache,
      );

      final digest = await useCase(loadModel: false);

      expect(digest.aiWritten, isFalse);
      expect(digest.lines, await useCase.facts());
      expect(writer.isAvailableCalls, 0);
      expect(writer.rewriteCalls, 0);
      expect(cache.markedAttempts, isEmpty);
      expect(cache.entry, isNull);
    },
  );

  test(
    'loadModel: false with the model in memory rewrites and caches',
    () async {
      final writer = FakeDigestWriter(
        loaded: true,
        output: 'A calm week overall.\nMost of it went on food.',
      );
      final cache = InMemoryDigestCache();
      final useCase = digestUseCase(
        now: () => launch,
        writer: writer,
        cache: cache,
      );
      final facts = await useCase.facts();

      final digest = await useCase(loadModel: false);

      expect(digest.aiWritten, isTrue);
      expect(digest.lines, [
        'A calm week overall.',
        'Most of it went on food.',
      ]);
      expect(writer.rewriteCalls, 1);
      expect(cache.markedAttempts, [launch]);
      expect(cache.entry?.factsKey, facts.join('|'));
      expect(cache.entry?.lines, digest.lines);
      expect(cache.entry?.writtenAt, launch);
    },
  );

  test('loadModel: true (default) may load the model', () async {
    final writer = FakeDigestWriter(loaded: false);
    final useCase = digestUseCase(
      now: () => launch,
      writer: writer,
      cache: InMemoryDigestCache(),
    );

    final digest = await useCase();

    expect(digest.aiWritten, isTrue);
    expect(writer.rewriteCalls, 1);
  });
}
