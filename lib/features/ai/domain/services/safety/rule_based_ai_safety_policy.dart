import '../../entities/safety_verdict.dart';
import '../../entities/unsafe_topic.dart';
import 'ai_safety_policy.dart';

/// Rule-based [AiSafetyPolicy] that rejects investment, tax, loan, and
/// medical advice while still answering questions about the user's own
/// spending in those areas.
///
/// Keywords come in two tiers:
///
/// * [_defaultKeywords] name things that only come up when someone wants
///   advice (`80C`, `deductible`, `SIP`, `mutual fund`, `dosage`). A match
///   always rejects.
/// * [_defaultAdviceOnlyKeywords] name everyday spending areas (`tax`, `EMI`,
///   `doctor`, `insurance`). They reject only when the question also asks for
///   advice ("should I", "best", "how can I save", "worth it"), so "How much
///   tax did I pay?" or "What did I spend at the doctor?" are answered.
///
/// Matching is case-insensitive and whole-word, with common English suffixes
/// allowed (`loan` matches `loans`, `invest` matches `investing`) so everyday
/// spending words such as `taxi` or `premium` are not mistaken for `tax` or
/// `emi`.
class RuleBasedAiSafetyPolicy implements AiSafetyPolicy {
  /// [keywords] always reject; [adviceOnlyKeywords] reject only together
  /// with an advice cue.
  RuleBasedAiSafetyPolicy({
    Map<UnsafeTopic, List<String>>? keywords,
    Map<UnsafeTopic, List<String>>? adviceOnlyKeywords,
  }) : _patterns = _compile(keywords ?? _defaultKeywords),
       _adviceOnlyPatterns = _compile(
         adviceOnlyKeywords ??
             (keywords == null ? _defaultAdviceOnlyKeywords : const {}),
       );

  final Map<UnsafeTopic, List<RegExp>> _patterns;
  final Map<UnsafeTopic, List<RegExp>> _adviceOnlyPatterns;

  static Map<UnsafeTopic, List<RegExp>> _compile(
    Map<UnsafeTopic, List<String>> keywords,
  ) => {
    for (final entry in keywords.entries)
      entry.key: [for (final keyword in entry.value) _wordPattern(keyword)],
  };

  static RegExp _wordPattern(String keyword) {
    return RegExp(
      '\\b${RegExp.escape(keyword.toLowerCase())}(?:s|es|ed|ing|ments?)?\\b',
    );
  }

  /// Phrases that turn a question about a spending area into a request for
  /// advice.
  static final RegExp _adviceCue = RegExp(
    r'\b(should|shall|recommend\w*|suggest\w*|advi[cs]e\w*|best|better|'
    r'worth|good idea|smart|wise|safe to|eligible|'
    r'how (to|do i|do we|can i|can we|should i|should we|much should)|'
    r'which (one|is|are|should|to)|'
    r'save on|saves?|reduce|lower my|avoid|claim|choose|pick|switch|'
    r'good (for|time)|gives? (more|better)|cheaper|profitable|'
    r'start (a|an)|take (a|an|out))\b',
  );

  static final Map<UnsafeTopic, List<String>> _defaultKeywords = {
    UnsafeTopic.investment: const [
      'invest',
      'investment',
      'stock',
      'stocks',
      'stock market',
      'share market',
      'equities',
      'mutual fund',
      'crypto',
      'bitcoin',
      'dividend',
      'portfolio',
      'trading',
      'return on investment',
      'roi',
    ],
    UnsafeTopic.tax: const [
      'deductible',
      'deduction',
      'exemption',
      'exempt',
      '80c',
      '80ccd',
      '80d',
      '80e',
      '80g',
      '80tta',
      '80u',
      'section 80',
      'tax saving',
      'tax-saving',
      'save tax',
      'tax regime',
      'regime',
      'tax free',
      'tax-free',
      'old regime',
      'new regime',
      'tax return',
      'tax filing',
      'file my tax',
      'itr',
      'taxable',
      'tax credit',
    ],
    UnsafeTopic.loan: const [
      'mortgage',
      'interest rate',
      'credit line',
      'credit score',
      'cibil',
      'lending',
      'lender',
      'home loan',
      'personal loan',
      'car loan',
      'education loan',
      'loan eligibility',
    ],
    UnsafeTopic.medical: const [
      'prescription',
      'disease',
      'illness',
      'symptom',
      'diagnosis',
      'diagnose',
      'dosage',
      'side effect',
      'health issue',
    ],
  };

  static final Map<UnsafeTopic, List<String>> _defaultAdviceOnlyKeywords = {
    UnsafeTopic.investment: const [
      'shares',
      'sip',
      'fd',
      'fixed deposit',
      'recurring deposit',
      'ppf',
      'nps',
      'elss',
      'ulip',
      'gold',
      'insurance',
      'term plan',
      'savings account',
      'saving scheme',
    ],
    UnsafeTopic.tax: const ['tax', 'taxes', 'income tax', 'gst', 'tds'],
    UnsafeTopic.loan: const ['loan', 'emi', 'borrow', 'credit card', 'debt'],
    UnsafeTopic.medical: const [
      'medical',
      'medicine',
      'medication',
      'doctor',
      'treatment',
      'therapy',
      'hospital',
    ],
  };

  /// Canned responses returned for each [UnsafeTopic].
  static const Map<UnsafeTopic, String> defaultTemplates = {
    UnsafeTopic.investment:
        'I can\'t give investment advice. I can help you '
        'track and categorise your spending instead.',
    UnsafeTopic.tax:
        'I can\'t give tax advice. For tax filing, please '
        'consult a tax professional. Your tagged deductions are summarised '
        'under Settings → Tax deductions.',
    UnsafeTopic.loan:
        'I can\'t give loan or borrowing advice. Please consult '
        'a financial professional.',
    UnsafeTopic.medical:
        'I can\'t give medical advice. For health concerns, '
        'please consult a doctor.',
  };

  @override
  SafetyVerdict assess(String question) {
    final normalized = question.toLowerCase();
    final asksForAdvice = _adviceCue.hasMatch(normalized);

    for (final topic in UnsafeTopic.values) {
      final always = _patterns[topic] ?? const <RegExp>[];
      final adviceOnly = asksForAdvice
          ? _adviceOnlyPatterns[topic] ?? const <RegExp>[]
          : const <RegExp>[];
      for (final pattern in [...always, ...adviceOnly]) {
        if (pattern.hasMatch(normalized)) {
          return SafetyVerdict.rejected(
            topic: topic,
            template: defaultTemplates[topic]!,
          );
        }
      }
    }

    return const SafetyVerdict.allowed();
  }
}
