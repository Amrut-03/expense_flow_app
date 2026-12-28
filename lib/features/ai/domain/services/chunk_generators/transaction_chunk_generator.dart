import '../../entities/chunk_inputs.dart';
import 'chunk_generator.dart';
import 'chunk_text_formatter.dart';

/// Generates a natural-language chunk for a single transaction.
///
/// Produces text like:
/// `₹500 spent on Dominos (Food) on Aug 2.`
class TransactionChunkGenerator
    implements ChunkGenerator<TransactionChunkInput> {
  @override
  String get chunkType => 'transaction';

  @override
  String generate(TransactionChunkInput input) {
    final amount = ChunkTextFormatter.currency(input.amount);
    final date = ChunkTextFormatter.date(input.date);
    final note = (input.note == null || input.note!.isEmpty)
        ? ''
        : ' — ${input.note}';

    // States only the user's own tag. Whether it is deductible depends on
    // their tax regime and limits, which the app doesn't know, so never claim
    // it (the model or lite mode would repeat that as tax advice).
    final tax = input.taxSection == null
        ? ''
        : ' You tagged this under section ${input.taxSection}.';

    return '$amount spent on ${input.merchant} '
        '(${input.categoryName}) on $date.$note$tax';
  }
}
