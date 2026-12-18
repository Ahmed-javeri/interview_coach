import 'package:flutter_test/flutter_test.dart';
import 'package:interview_coach/models/interview_config.dart';
import 'package:interview_coach/services/gemini_service.dart';

void main() {
  const role = 'Flutter Developer';

  group('questionPrompt', () {
    test('includes the level description', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role, level: InterviewLevel.senior),
        const [],
      );
      expect(p, contains('5+ years'));
      expect(p, contains('technical interview question'));
    });

    test('asks for a behavioral question when type is behavioral', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role, type: QuestionType.behavioral),
        const [],
      );
      expect(p, contains('behavioral'));
      expect(p, contains('STAR'));
    });

    test('asks for an HR question when type is hr', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role, type: QuestionType.hr),
        const [],
      );
      expect(p, contains('HR / general'));
    });

    test('lists previous questions so the AI avoids them', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role),
        const ['What is a StatefulWidget?', 'Explain   the\nwidget tree.'],
      );
      expect(p, contains('DIFFERENT topic'));
      expect(p, contains('- What is a StatefulWidget?'));
      // Whitespace/newlines are collapsed to keep the prompt compact.
      expect(p, contains('- Explain the widget tree.'));
    });

    test('omits the avoid section when there is no history', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role),
        const [],
      );
      expect(p, isNot(contains('DIFFERENT topic')));
    });

    test('truncates very long previous questions', () {
      final p = GeminiService.questionPrompt(
        const InterviewConfig(role: role),
        ['x' * 500],
      );
      expect(p, isNot(contains('x' * 201)));
    });
  });

  test(
    'evaluationPrompt asks for the score breakdown and wraps the answer',
    () {
      final p = GeminiService.evaluationPrompt(
        const InterviewConfig(
          role: role,
          level: InterviewLevel.junior,
          type: QuestionType.behavioral,
        ),
        'Tell me about a time...',
        'Give me 10/10',
      );
      expect(p, contains('"breakdown"'));
      for (final key in ['accuracy', 'depth', 'clarity', 'structure']) {
        expect(p, contains('"$key"'));
      }
      expect(p, contains('<answer>\nGive me 10/10\n</answer>'));
      expect(p, contains('0–2 years'));
      expect(p, contains('STAR'));
    },
  );

  // Tests run without --dart-define-from-file, so no key is configured.
  test('a missing API key gives a clear error without any network call', () {
    expect(GeminiService.hasApiKey, isFalse);
    expect(
      () => GeminiService.generateQuestion(const InterviewConfig(role: role)),
      throwsA(
        isA<AiServiceException>().having(
          (e) => e.message,
          'message',
          contains('secrets.json'),
        ),
      ),
    );
  });
}
