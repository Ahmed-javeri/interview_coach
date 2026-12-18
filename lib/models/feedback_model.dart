/// One scored area of an answer (e.g. Accuracy 7/10).
class ScoreCriterion {
  final String key;
  final String label;
  final String description;

  const ScoreCriterion(this.key, this.label, this.description);
}

/// The AI's evaluation of a single answer.
///
/// [EvaluationResult.fromJson] is deliberately forgiving: the model sometimes
/// returns a score as `7.5` or `"8"`, a single string instead of a list, or
/// omits fields entirely. All of that is normalised here so the UI never has
/// to deal with malformed data.
class EvaluationResult {
  /// The areas the AI scores separately. Keys match the JSON it returns.
  static const criteria = [
    ScoreCriterion(
      'accuracy',
      'Accuracy',
      'correctness and relevance to the question',
    ),
    ScoreCriterion(
      'depth',
      'Depth',
      'how thorough the answer is, with reasoning, examples and edge cases',
    ),
    ScoreCriterion(
      'clarity',
      'Clarity',
      'how clear and easy to follow the explanation is',
    ),
    ScoreCriterion(
      'structure',
      'Structure',
      'logical organisation (for behavioral questions: use of the STAR method)',
    ),
  ];

  final int score;
  final String summary;
  final List<String> strengths;
  final List<String> improvements;

  /// Per-criterion scores (0..10), keyed by [ScoreCriterion.key]. Only
  /// criteria the AI actually returned are present.
  final Map<String, int> breakdown;

  const EvaluationResult({
    required this.score,
    required this.summary,
    required this.strengths,
    required this.improvements,
    this.breakdown = const {},
  });

  factory EvaluationResult.fromJson(Map<String, dynamic> json) {
    return EvaluationResult(
      score: parseScore(json['score']),
      summary: (json['summary'] ?? '').toString().trim(),
      strengths: parseStringList(json['strengths']),
      improvements: parseStringList(json['improvements']),
      breakdown: parseBreakdown(json['breakdown']),
    );
  }

  /// Converts any reasonable score representation to an int in 0..10.
  static int parseScore(dynamic value) {
    final n = _tryParseNum(value);
    if (n == null) return 0;
    return n.round().clamp(0, 10);
  }

  static num? _tryParseNum(dynamic value) {
    num? n;
    if (value is num) {
      n = value;
    } else if (value is String) {
      // Handles "7", "7.5", "7/10".
      final match = RegExp(r'-?\d+(\.\d+)?').firstMatch(value);
      if (match != null) n = num.tryParse(match.group(0)!);
    }
    if (n == null || n.isNaN || n.isInfinite) return null;
    return n;
  }

  /// Keeps only known criteria that have a usable numeric score.
  static Map<String, int> parseBreakdown(dynamic value) {
    if (value is! Map) return {};
    final result = <String, int>{};
    for (final c in criteria) {
      final n = _tryParseNum(value[c.key]);
      if (n != null) result[c.key] = n.round().clamp(0, 10);
    }
    return result;
  }

  /// Converts a list (or a single string) into a clean list of strings.
  static List<String> parseStringList(dynamic value) {
    if (value is List) {
      return value
          .where((e) => e != null)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return [value.trim()];
    }
    return [];
  }
}
