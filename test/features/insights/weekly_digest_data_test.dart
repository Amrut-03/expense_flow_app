import 'dart:io';

import 'package:expense_flow_app/features/ai/domain/services/answer/device_capability.dart';
import 'package:expense_flow_app/features/ai/domain/services/gemma/gemma_manager.dart';
import 'package:expense_flow_app/features/insights/data/weekly_digest_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class _Ram implements DeviceCapability {
  @override
  Future<int?> totalRamMb() async => 8000;
}

class _FakeGemma implements GemmaManager {
  bool loaded = false;

  @override
  bool get isModelLoaded => loaded;
  @override
  Future<bool> hasActiveModel() async => true;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> installDefaultModel({void Function(int)? onProgress}) async {}
  @override
  Future<void> downloadModel({
    required String url,
    void Function(int)? onProgress,
  }) async {}
  @override
  Future<bool> isModelDownloaded({required String modelId}) async => true;
  @override
  Future<Stream<String>> generateResponse(
    String prompt, {
    String? systemInstruction,
  }) async => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

void main() {
  test('GemmaDigestWriter.isLoaded mirrors GemmaManager.isModelLoaded', () {
    final gemma = _FakeGemma();
    final writer = GemmaDigestWriter(gemma: gemma, device: _Ram());

    expect(writer.isLoaded, isFalse);
    gemma.loaded = true;
    expect(writer.isLoaded, isTrue);
    gemma.loaded = false;
    expect(writer.isLoaded, isFalse);
  });

  group('HiveDigestCache attempt time', () {
    late Directory dir;
    late Box<dynamic> box;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('digest_cache_test');
      Hive.init(dir.path);
      box = await Hive.openBox<dynamic>('digest_state');
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('is null before any attempt', () {
      expect(HiveDigestCache(box).lastAttemptAt(), isNull);
    });

    test('round-trips and survives a box reopen', () async {
      final at = DateTime(2026, 12, 28, 9, 15, 30);
      await HiveDigestCache(box).markAttempt(at);
      expect(HiveDigestCache(box).lastAttemptAt(), at);

      await Hive.close();
      Hive.init(dir.path);
      box = await Hive.openBox<dynamic>('digest_state');
      expect(HiveDigestCache(box).lastAttemptAt(), at);
    });

    test('is stored apart from the cached rewrite', () async {
      final cache = HiveDigestCache(box);
      final written = DateTime(2026, 12, 27, 20);
      final tried = DateTime(2026, 12, 28, 9);
      await cache.write('k', const ['line'], written);
      await cache.markAttempt(tried);

      expect(cache.read()?.writtenAt, written);
      expect(cache.read()?.lines, ['line']);
      expect(cache.lastAttemptAt(), tried);
    });

    test('ignores a corrupt attempt value', () async {
      await box.put('weekly_digest_ai_attempt', 'not a time');
      expect(HiveDigestCache(box).lastAttemptAt(), isNull);
    });
  });
}
