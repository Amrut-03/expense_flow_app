// Guards the ChatBloc lifetime across sign-out / sign-in.
//
// The /chat route creates its bloc with `BlocProvider(create: (_) =>
// sl<ChatBloc>())`, so the provider closes the bloc when the tab shell is torn
// down (sign-out navigates to /login, outside the shell). If ChatBloc is a
// get_it singleton, the next sign-in receives that same closed bloc: sending a
// question throws "Cannot add new events after calling close" and the previous
// user's messages are still in its state. Registering it as a factory gives
// every provider its own fresh bloc.
//
// What these tests do NOT cover: the real `initDependencyInjection()` (it needs
// opened Hive boxes and Firebase) and the real go_router shell. The widget
// tests use a local GetIt registered the same way production does; the source
// guard below checks the production registration text directly.

import 'dart:io';

import 'package:expense_flow_app/features/ai/domain/entities/chat_turn.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/ask_question_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_bloc.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_event.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

/// Answers every question with a fixed reply, synchronously streamed.
class _FakeAskQuestion extends Fake implements AskQuestionUseCase {
  final List<String> questions = [];

  @override
  Stream<String> call(
    String question, {
    int topK = AskQuestionUseCase.defaultTopK,
    double minScore = 0.0,
    List<ChatTurn> history = const [],
  }) {
    questions.add(question);
    return Stream.value('Answer to $question');
  }
}

/// Mirrors the production registration in
/// lib/core/di/injection_container.dart (`sl.registerFactory(() => ChatBloc(...))`).
void _registerLikeProduction(GetIt getIt, AskQuestionUseCase ask) {
  getIt.registerFactory(() => ChatBloc(askQuestion: ask));
}

/// Mounts the chat provider the same way the /chat route does and hands back
/// the bloc it created.
Future<ChatBloc> _mountChat(WidgetTester tester, GetIt getIt) async {
  late ChatBloc captured;
  await tester.pumpWidget(
    BlocProvider<ChatBloc>(
      create: (_) => getIt<ChatBloc>(),
      child: Builder(
        builder: (context) {
          captured = context.read<ChatBloc>();
          return const SizedBox();
        },
      ),
    ),
  );
  return captured;
}

/// Simulates sign-out: the shell (and the provider in it) leaves the tree.
Future<void> _signOut(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox());

void main() {
  late GetIt getIt;
  late _FakeAskQuestion ask;

  setUp(() {
    getIt = GetIt.asNewInstance();
    ask = _FakeAskQuestion();
    _registerLikeProduction(getIt, ask);
  });

  tearDown(() => getIt.reset());

  testWidgets(
    'after sign-out and sign-in the chat gets a fresh, open bloc with no '
    'messages from the previous user',
    (tester) async {
      final first = await _mountChat(tester, getIt);
      first.add(const SendQuestion('user A question'));
      await tester.pump();
      await tester.pump();

      expect(first.state, isA<ChatAnswer>());
      expect(first.state.messages.map((m) => m.text), [
        'user A question',
        'Answer to user A question',
      ]);

      await _signOut(tester);
      expect(first.isClosed, isTrue, reason: 'provider owns and closes it');

      final second = await _mountChat(tester, getIt);

      // Checked in the order a user hits them: a closed bloc rejects the
      // question, and stale state shows the previous user's chat.
      expect(
        second.isClosed,
        isFalse,
        reason: 'a closed bloc throws on add(SendQuestion)',
      );
      expect(
        second.state.messages,
        isEmpty,
        reason: 'previous user messages leaked into the new session',
      );
      expect(second.state, isA<ChatInitial>());
      expect(identical(second, first), isFalse);

      expect(
        () => second.add(const SendQuestion('user B question')),
        returnsNormally,
      );
      await tester.pump();
      await tester.pump();

      expect(second.state.messages.map((m) => m.text), [
        'user B question',
        'Answer to user B question',
      ]);
      // The new user's question was sent without the old conversation.
      expect(ask.questions, ['user A question', 'user B question']);
    },
  );

  testWidgets('the same mounted provider keeps one bloc across rebuilds', (
    tester,
  ) async {
    // The tab shell keeps the chat branch mounted while switching tabs; a
    // rebuild of the provider must not swap in a new bloc and drop the chat.
    final first = await _mountChat(tester, getIt);
    first.add(const SendQuestion('keep me'));
    await tester.pump();
    await tester.pump();

    final afterRebuild = await _mountChat(tester, getIt);

    expect(identical(afterRebuild, first), isTrue);
    expect(afterRebuild.isClosed, isFalse);
    expect(afterRebuild.state.messages.first.text, 'keep me');
  });

  test('each resolve returns a distinct ChatBloc (factory contract)', () async {
    final a = getIt<ChatBloc>();
    final b = getIt<ChatBloc>();
    addTearDown(a.close);
    addTearDown(b.close);

    expect(identical(a, b), isFalse);
  });

  test('production DI registers ChatBloc as a factory, not a singleton', () {
    // Static source check: initDependencyInjection() cannot run in a unit
    // test (Hive boxes, Firebase), so this reads the registration text. It
    // proves which get_it method wraps `ChatBloc(`, nothing about runtime.
    final source = File(
      'lib/core/di/injection_container.dart',
    ).readAsStringSync();
    final registration = RegExp(
      r'(?:sl|GetIt\.instance)\s*\.\s*(register\w*)\s*(?:<[^>]*>)?\s*\(\s*\(\s*\)\s*(?:=>|\{)\s*(?:return\s+)?ChatBloc\s*\(',
    ).allMatches(source).map((m) => m.group(1)).toList();

    expect(
      registration,
      ['registerFactory'],
      reason:
          'ChatBloc must be registered exactly once, as a factory. A '
          'singleton is closed by the /chat BlocProvider on sign-out and '
          'then handed out again, closed, on the next sign-in.',
    );
  });

  test('the /chat route lets its BlocProvider create (and own) the bloc', () {
    // Static source check of lib/core/router/app_router.dart. A
    // `BlocProvider.value(value: sl<ChatBloc>())` would never close the bloc,
    // leaking each factory instance; `create:` pairs with the factory above.
    final source = File('lib/core/router/app_router.dart').readAsStringSync();

    expect(
      RegExp(
        r'BlocProvider(?:<ChatBloc>)?\s*\(\s*create:\s*\(_\)\s*=>\s*sl<ChatBloc>\(\)',
      ).hasMatch(source),
      isTrue,
    );
    expect(
      RegExp(r'BlocProvider\.value\(\s*value:\s*sl<ChatBloc>').hasMatch(source),
      isFalse,
    );
  });
}
