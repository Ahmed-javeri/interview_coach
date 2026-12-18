import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:interview_coach/models/interview_config.dart';
import 'package:interview_coach/services/history_service.dart';
import 'package:interview_coach/services/report_service.dart';

SessionResult _session({
  required String role,
  required int score,
  String answer = 'A StatefulWidget keeps mutable state in a State object.',
  DateTime? date,
  InterviewLevel level = InterviewLevel.mid,
  QuestionType type = QuestionType.technical,
}) => SessionResult(
  role: role,
  question:
      'What does this code print?\n```dart\nvoid main() {\n  print(1 + 1);\n}\n```\nExplain **why**.',
  answer: answer,
  score: score,
  summary: 'Solid answer → but missing lifecycle details ✓ 🎉',
  strengths: const ['Correct core idea', 'Good example'],
  improvements: const ['Mention initState and dispose'],
  date: date ?? DateTime(2026, 12, 7, 14, 5),
  level: level,
  type: type,
  breakdown: const {'accuracy': 8, 'depth': 5, 'clarity': 7, 'structure': 6},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'builds a full report, including an answer longer than a page',
    () async {
      final longAnswer = List.filled(
        120,
        'This is a very long spoken answer that goes on and on.',
      ).join(' ');
      final sessions = [
        _session(role: 'Flutter Developer', score: 8),
        _session(
          role: 'React Developer',
          score: 4,
          answer: longAnswer,
          level: InterviewLevel.senior,
          type: QuestionType.behavioral,
        ),
        _session(role: 'Flutter Developer', score: 6),
      ];

      final bytes = await ReportService.buildFullReport(
        sessions,
        now: DateTime(2026, 12, 7, 1, 30),
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(10000));

      // Handy for eyeballing the layout: set REPORT_PREVIEW to a file path.
      final preview = Platform.environment['REPORT_PREVIEW'];
      if (preview != null) File(preview).writeAsBytesSync(bytes);
    },
  );

  test('builds a single-session report', () async {
    final bytes = await ReportService.buildSessionReport(
      _session(role: 'Data Analyst', score: 7),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('file names', () {
    expect(
      ReportService.fileName(now: DateTime(2026, 12, 7)),
      'InterviewAI_Report_2026-12-07.pdf',
    );
    expect(
      ReportService.fileName(
        session: _session(role: 'UI/UX Designer', score: 5),
      ),
      'InterviewAI_UI_UX_Designer_2026-12-07_1405.pdf',
    );
  });

  test('markdown becomes readable plain text', () {
    expect(
      ReportService.plainText('Explain **this**:\n```dart\nfoo();\n```'),
      'Explain this:\nfoo();',
    );
  });

  test('characters the font cannot draw are replaced', () {
    expect(ReportService.cleanForPdf('a → b ✓ done 🎉'), 'a -> b - done ');
  });
}
