import 'package:flutter_test/flutter_test.dart';
import 'package:interview_coach/models/feedback_model.dart';

void main() {
  group('EvaluationResult.parseScore', () {
    test('accepts ints', () => expect(EvaluationResult.parseScore(7), 7));
    test('rounds doubles', () => expect(EvaluationResult.parseScore(7.5), 8));
    test(
      'parses numeric strings',
      () => expect(EvaluationResult.parseScore('6'), 6),
    );
    test(
      'parses "x/10" strings',
      () => expect(EvaluationResult.parseScore('9/10'), 9),
    );
    test('clamps to 0..10', () {
      expect(EvaluationResult.parseScore(42), 10);
      expect(EvaluationResult.parseScore(-3), 0);
    });
    test('defaults to 0 for junk', () {
      expect(EvaluationResult.parseScore(null), 0);
      expect(EvaluationResult.parseScore('n/a'), 0);
      expect(EvaluationResult.parseScore(double.nan), 0);
    });
  });

  group('EvaluationResult.parseStringList', () {
    test('keeps non-empty strings from a list', () {
      expect(EvaluationResult.parseStringList(['a', ' ', null, 3]), ['a', '3']);
    });
    test(
      'wraps a single string',
      () => expect(EvaluationResult.parseStringList('only one'), ['only one']),
    );
    test(
      'returns empty for null',
      () => expect(EvaluationResult.parseStringList(null), isEmpty),
    );
  });

  test('fromJson tolerates a messy model response', () {
    final r = EvaluationResult.fromJson({
      'score': '8.4',
      'strengths': 'Clear explanation',
      // summary and improvements missing
    });
    expect(r.score, 8);
    expect(r.summary, '');
    expect(r.strengths, ['Clear explanation']);
    expect(r.improvements, isEmpty);
  });

  group('EvaluationResult.parseBreakdown', () {
    test('keeps known criteria and normalises values', () {
      final b = EvaluationResult.parseBreakdown({
        'accuracy': 8,
        'depth': '6.6',
        'clarity': 42,
        'structure': 'n/a',
        'unknown': 5,
      });
      expect(b, {'accuracy': 8, 'depth': 7, 'clarity': 10});
    });

    test('returns empty when missing or not a map', () {
      expect(EvaluationResult.parseBreakdown(null), isEmpty);
      expect(EvaluationResult.parseBreakdown([1, 2]), isEmpty);
    });

    test('fromJson reads the breakdown', () {
      final r = EvaluationResult.fromJson({
        'score': 7,
        'breakdown': {'accuracy': 7, 'depth': 5},
      });
      expect(r.breakdown, {'accuracy': 7, 'depth': 5});
    });
  });
}
