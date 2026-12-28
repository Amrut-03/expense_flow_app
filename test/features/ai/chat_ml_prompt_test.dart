import 'package:expense_flow_app/features/ai/data/gemma/gemma_manager_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wraps system and user turns and opens the assistant turn', () {
    expect(
      GemmaManagerImpl.chatMlPrompt('Hi', 'Be brief.'),
      '<|im_start|>system\nBe brief.<|im_end|>\n'
      '<|im_start|>user\nHi<|im_end|>\n'
      '<|im_start|>assistant\n',
    );
  });

  test('omits the system turn when there is no instruction', () {
    expect(
      GemmaManagerImpl.chatMlPrompt('Hi', null),
      '<|im_start|>user\nHi<|im_end|>\n<|im_start|>assistant\n',
    );
  });
}
