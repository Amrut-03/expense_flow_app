// PrepareAiModelUseCase's mobile-data check: what the banner relies on to
// ask before a ~547 MB download.

import 'package:expense_flow_app/features/ai/domain/usecases/prepare_ai_model_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/ai_model_fakes.dart';

PrepareAiModelUseCase _useCase({Future<bool> Function()? isOnMobileData}) =>
    PrepareAiModelUseCase(
      gemma: FakeGemmaManager(),
      device: FakeRam(8000),
      isOnMobileData: isOnMobileData,
    );

void main() {
  test('reports mobile data when the check says so', () async {
    expect(
      await _useCase(isOnMobileData: () async => true).isOnMobileData(),
      isTrue,
    );
  });

  test('reports not mobile when the check says so', () async {
    expect(
      await _useCase(isOnMobileData: () async => false).isOnMobileData(),
      isFalse,
    );
  });

  test('a throwing check counts as not mobile', () async {
    final useCase = _useCase(
      isOnMobileData: () async => throw StateError('platform channel'),
    );
    expect(await useCase.isOnMobileData(), isFalse);
  });

  test('a synchronously throwing check counts as not mobile', () async {
    final useCase = _useCase(isOnMobileData: () => throw StateError('sync'));
    expect(await useCase.isOnMobileData(), isFalse);
  });

  test('no check injected means not mobile', () async {
    expect(await _useCase().isOnMobileData(), isFalse);
  });

  test('download size defaults to 547 MB', () {
    expect(_useCase().downloadSizeMb, 547);
  });
}
