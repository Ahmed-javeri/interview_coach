import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:interview_coach/models/interview_config.dart';
import 'package:interview_coach/services/history_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessionResult _session(String role, int score) => SessionResult(
  role: role,
  question: 'Q',
  answer: 'A',
  score: score,
  summary: 'S',
  strengths: const ['s1'],
  improvements: const ['i1'],
  date: DateTime(2026, 1, 1),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('saves newest first and round-trips', () async {
    await HistoryService.saveSession(_session('Flutter Developer', 6));
    await HistoryService.saveSession(_session('React Developer', 9));

    final sessions = await HistoryService.getSessions();
    expect(sessions.map((s) => s.role), [
      'React Developer',
      'Flutter Developer',
    ]);
    expect(sessions.first.score, 9);
  });

  test('keeps at most 50 sessions', () async {
    for (var i = 0; i < 55; i++) {
      await HistoryService.saveSession(_session('Role', i % 11));
    }
    expect((await HistoryService.getSessions()).length, 50);
  });

  test('computes stats', () async {
    await HistoryService.saveSession(_session('A', 4));
    await HistoryService.saveSession(_session('B', 8));
    await HistoryService.saveSession(_session('B', 9));

    final stats = await HistoryService.getStats();
    expect(stats['totalSessions'], 3);
    expect(stats['avgScore'], 7.0);
    expect(stats['bestScore'], 9);
    expect(stats['topRole'], 'B');
  });

  test('a corrupted entry does not break loading or saving', () async {
    SharedPreferences.setMockInitialValues({
      'interview_sessions': [
        'not json',
        jsonEncode({'role': 'Old', 'score': 7.5, 'date': 'bad date'}),
      ],
    });

    final sessions = await HistoryService.getSessions();
    expect(sessions, hasLength(1));
    expect(sessions.single.score, 8);

    await HistoryService.saveSession(_session('New', 5));
    expect((await HistoryService.getSessions()).first.role, 'New');
  });

  test('clearHistory empties everything', () async {
    await HistoryService.saveSession(_session('A', 4));
    await HistoryService.clearHistory();
    expect(await HistoryService.getSessions(), isEmpty);
  });

  test('round-trips level, type and breakdown', () async {
    await HistoryService.saveSession(
      SessionResult(
        role: 'React Developer',
        question: 'Q',
        answer: 'A',
        score: 7,
        summary: 'S',
        strengths: const [],
        improvements: const [],
        date: DateTime(2026, 1, 1),
        level: InterviewLevel.senior,
        type: QuestionType.behavioral,
        breakdown: const {'accuracy': 7, 'clarity': 9},
      ),
    );
    final s = (await HistoryService.getSessions()).single;
    expect(s.level, InterviewLevel.senior);
    expect(s.type, QuestionType.behavioral);
    expect(s.breakdown, {'accuracy': 7, 'clarity': 9});
    expect(s.config.subtitle, 'Senior · Behavioral');
  });

  test('old sessions without level/type default to Mid / Technical', () async {
    SharedPreferences.setMockInitialValues({
      'interview_sessions': [
        jsonEncode({
          'role': 'Old',
          'question': 'Q',
          'answer': 'A',
          'score': 6,
          'summary': 'S',
          'strengths': [],
          'improvements': [],
          'date': '2026-01-01T00:00:00.000',
        }),
      ],
    });
    final s = (await HistoryService.getSessions()).single;
    expect(s.level, InterviewLevel.mid);
    expect(s.type, QuestionType.technical);
    expect(s.breakdown, isEmpty);
  });

  test('recentQuestions returns newest questions for that role only', () async {
    for (var i = 1; i <= 3; i++) {
      await HistoryService.saveSession(
        SessionResult(
          role: 'Flutter Developer',
          question: 'Flutter Q$i',
          answer: 'A',
          score: 5,
          summary: '',
          strengths: const [],
          improvements: const [],
          date: DateTime(2026, 1, i),
        ),
      );
    }
    await HistoryService.saveSession(_session('React Developer', 5));

    final recent = await HistoryService.recentQuestions(
      'Flutter Developer',
      limit: 2,
    );
    expect(recent, ['Flutter Q3', 'Flutter Q2']);
  });
}
