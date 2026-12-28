// TEXT CHECK of lib/core/di/injection_container.dart, not a runtime test.
//
// The default on-device model must come from a fixed Hugging Face commit,
// not the moving `main` branch, and must carry the size and SHA-256 that
// GemmaManagerImpl checks after download. The values live inside a const
// GemmaModelConfig in the DI setup, which can't be built in a unit test
// (it needs Firebase, Hive and the native runtime), so the source is read.

import 'dart:io';

import 'package:expense_flow_app/features/ai/domain/usecases/prepare_ai_model_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/ai_model_fakes.dart';

const _pinnedCommit = '49bfd323c25c9dae2118906e1f3ffd16e0729b13';

void main() {
  late String source;

  setUpAll(() {
    source = File('lib/core/di/injection_container.dart').readAsStringSync();
  });

  String field(String name) {
    final m = RegExp('$name:\\s*([^,]+),').firstMatch(source);
    expect(m, isNotNull, reason: '$name not found in injection_container');
    return m!.group(1)!.trim();
  }

  String unquote(String v) => v.replaceAll(RegExp(r"^'|'$"), '');

  test('default model URL is pinned to a commit, not main', () {
    final url = unquote(field('defaultModelUrl'));
    expect(url, startsWith('https://huggingface.co/'));
    expect(url, contains('/resolve/$_pinnedCommit/'));
    expect(url, isNot(contains('/resolve/main/')));
    expect(url, endsWith('.task'));
    // Nowhere else in the file either (e.g. a second config).
    expect(source, isNot(contains('/resolve/main/')));
  });

  test('default model has a 64-char lowercase SHA-256 and its size', () {
    final sha = unquote(field('defaultModelSha256'));
    expect(sha, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(int.parse(field('defaultModelSizeBytes')), 546660344);
  });

  test('size shown to the user matches the pinned file size', () {
    final bytes = int.parse(field('defaultModelSizeBytes'));
    final useCase = PrepareAiModelUseCase(
      gemma: FakeGemmaManager(),
      device: FakeRam(8000),
    );
    expect(useCase.downloadSizeMb, (bytes / 1000000).round());
  });
}
