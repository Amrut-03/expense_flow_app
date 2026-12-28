import 'package:expense_flow_app/features/insights/domain/usecases/weekly_digest_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/weekly_digest_fakes.dart';

/// Use-case behaviour that does not need the `loadModel` flag, so these
/// tests also compile against the code before the startup fix.
void main() {
  final launch = DateTime(2026, 12, 28, 9);
  late DateTime clock;

  setUp(() => clock = launch);

  test('a rejected rewrite still counts as an attempt: no retry 1 h later, '
      'retry 13 h later', () async {
    // A number that is not in the facts fails DigestFaithfulness.
    final writer = FakeDigestWriter(
      loaded: true,
      output: 'You spent ₹99,999 this week.',
    );
    final cache = InMemoryDigestCache();
    final useCase = digestUseCase(
      now: () => clock,
      writer: writer,
      cache: cache,
    );

    final first = await useCase();
    expect(first.aiWritten, isFalse);
    expect(first.lines, await useCase.facts());
    expect(writer.rewriteCalls, 1);
    expect(cache.entry, isNull, reason: 'rejected output is never cached');

    clock = launch.add(const Duration(hours: 1));
    final second = await useCase();
    expect(second.aiWritten, isFalse);
    expect(writer.rewriteCalls, 1, reason: 'next launch must not rerun');

    clock = launch.add(const Duration(hours: 13));
    await useCase();
    expect(writer.rewriteCalls, 2);
    expect(cache.markedAttempts, [
      launch,
      launch.add(const Duration(hours: 13)),
    ]);
  });

  test(
    'the 12 h window is half-open: exactly 12 h later may try again',
    () async {
      final writer = FakeDigestWriter(loaded: true);
      final cache = InMemoryDigestCache()
        ..attempt = launch.subtract(
          GenerateWeeklyDigestUseCase.minRewriteInterval,
        );
      final useCase = digestUseCase(
        now: () => clock,
        writer: writer,
        cache: cache,
      );

      await useCase();

      expect(writer.rewriteCalls, 1);
    },
  );

  test('with no attempt record, a recent rewrite for older facts still '
      'blocks the model (falls back to writtenAt)', () async {
    final writer = FakeDigestWriter(loaded: true);
    final cache = InMemoryDigestCache()
      ..entry = (
        factsKey: 'older facts',
        lines: const ['Old line'],
        writtenAt: launch.subtract(const Duration(hours: 1)),
      );
    final useCase = digestUseCase(
      now: () => clock,
      writer: writer,
      cache: cache,
    );

    final digest = await useCase();

    expect(digest.aiWritten, isFalse);
    expect(digest.lines, await useCase.facts());
    expect(writer.rewriteCalls, 0);
  });

  test('an unavailable model is not recorded as an attempt', () async {
    final writer = FakeDigestWriter(loaded: true, available: false);
    final cache = InMemoryDigestCache();
    final useCase = digestUseCase(
      now: () => clock,
      writer: writer,
      cache: cache,
    );

    await useCase();

    expect(writer.isAvailableCalls, 1);
    expect(writer.rewriteCalls, 0);
    expect(cache.markedAttempts, isEmpty);
  });

  test(
    'a build without the model ignores a cached rewrite of the same facts',
    () async {
      final cache = InMemoryDigestCache();
      final useCase = digestUseCase(now: () => clock, cache: cache);
      final facts = await useCase.facts();
      cache.entry = (
        factsKey: facts.join('|'),
        lines: const ['Model-written line'],
        writtenAt: launch.subtract(const Duration(days: 1)),
      );

      final digest = await useCase();

      expect(digest, WeeklyDigest(lines: facts, aiWritten: false));
    },
  );

  test('with a writer, a cached rewrite of the same facts is reused without '
      'running the model', () async {
    final writer = FakeDigestWriter(loaded: true);
    final cache = InMemoryDigestCache();
    final useCase = digestUseCase(
      now: () => clock,
      writer: writer,
      cache: cache,
    );
    final facts = await useCase.facts();
    cache.entry = (
      factsKey: facts.join('|'),
      lines: const ['Model-written line'],
      writtenAt: launch.subtract(const Duration(days: 1)),
    );

    final digest = await useCase();

    expect(
      digest,
      const WeeklyDigest(lines: ['Model-written line'], aiWritten: true),
    );
    expect(writer.rewriteCalls, 0);
    expect(writer.isAvailableCalls, 0);
  });

  test('allowModel: false never touches the model', () async {
    final writer = FakeDigestWriter(loaded: true);
    final cache = InMemoryDigestCache();
    final useCase = digestUseCase(
      now: () => clock,
      writer: writer,
      cache: cache,
    );

    final digest = await useCase(allowModel: false);

    expect(digest.aiWritten, isFalse);
    expect(writer.isAvailableCalls, 0);
    expect(writer.rewriteCalls, 0);
    expect(cache.markedAttempts, isEmpty);
  });
}
