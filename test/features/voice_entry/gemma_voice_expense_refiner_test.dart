import 'dart:async';

import 'package:expense_flow_app/features/ai/domain/services/answer/device_capability.dart';
import 'package:expense_flow_app/features/ai/domain/services/gemma/gemma_manager.dart';
import 'package:expense_flow_app/features/voice_entry/data/gemma_voice_expense_refiner.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ram implements DeviceCapability {
  @override
  Future<int?> totalRamMb() async => 8000;
}

/// Streams [tokens] and records whether the consumer cancelled early.
class _StreamingGemma implements GemmaManager {
  _StreamingGemma(this.tokens);

  final List<String> tokens;
  bool cancelled = false;

  @override
  Future<Stream<String>> generateResponse(
    String prompt, {
    String? systemInstruction,
  }) async {
    late final StreamController<String> c;
    c = StreamController<String>(
      onListen: () async {
        for (final t in tokens) {
          if (cancelled) return;
          c.add(t);
          await Future<void>.delayed(Duration.zero);
        }
        await c.close();
      },
      onCancel: () => cancelled = true,
    );
    return c.stream;
  }

  @override
  Future<bool> hasActiveModel() async => true;
  @override
  bool get isModelLoaded => true;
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
  Future<void> dispose() async {}
}

void main() {
  test('stops generating once the JSON object closes', () async {
    final gemma = _StreamingGemma([
      '{"amount": 20, ',
      '"title": "chai"}',
      ' Here is some extra chatter',
      ' that should never be read.',
    ]);
    final refiner = GemmaVoiceExpenseRefiner(gemma: gemma, device: _Ram());

    final raw = await refiner.extract('chai 20 rupees', categories: ['food']);

    expect(raw, '{"amount": 20, "title": "chai"}');
    expect(gemma.cancelled, isTrue);
  });

  test('returns everything when the model never closes the object', () async {
    final gemma = _StreamingGemma(['no json here']);
    final refiner = GemmaVoiceExpenseRefiner(gemma: gemma, device: _Ram());

    expect(await refiner.extract('x', categories: const []), 'no json here');
  });
}
