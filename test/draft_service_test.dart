import 'package:flutter_test/flutter_test.dart';
import 'package:interview_coach/models/interview_config.dart';
import 'package:interview_coach/services/draft_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const flutterMid = InterviewConfig(role: 'Flutter Developer');
  const flutterSenior = InterviewConfig(
    role: 'Flutter Developer',
    level: InterviewLevel.senior,
  );

  group('DraftService', () {
    test('saves and restores a draft', () async {
      await DraftService.save(
        flutterMid,
        question: 'What is a Widget?',
        answer: 'A widget is...',
      );
      final draft = await DraftService.load(flutterMid);
      expect(draft, isNotNull);
      expect(draft!.question, 'What is a Widget?');
      expect(draft.answer, 'A widget is...');
    });

    test('drafts are separate per level/type', () async {
      await DraftService.save(flutterMid, question: 'Q', answer: 'A');
      expect(await DraftService.load(flutterSenior), isNull);
    });

    test('saving an empty answer removes the draft', () async {
      await DraftService.save(flutterMid, question: 'Q', answer: 'A');
      await DraftService.save(flutterMid, question: 'Q', answer: '   ');
      expect(await DraftService.load(flutterMid), isNull);
    });

    test('clear removes the draft', () async {
      await DraftService.save(flutterMid, question: 'Q', answer: 'A');
      await DraftService.clear(flutterMid);
      expect(await DraftService.load(flutterMid), isNull);
    });

    test('a corrupted draft is ignored', () async {
      SharedPreferences.setMockInitialValues({
        'draft_${flutterMid.storageKey}': 'not json',
      });
      expect(await DraftService.load(flutterMid), isNull);
    });
  });

  group('InterviewPreferences', () {
    test('defaults to Mid-level Technical', () async {
      final (level, type) = await InterviewPreferences.load();
      expect(level, InterviewLevel.mid);
      expect(type, QuestionType.technical);
    });

    test('remembers the last choice', () async {
      await InterviewPreferences.save(InterviewLevel.senior, QuestionType.hr);
      final (level, type) = await InterviewPreferences.load();
      expect(level, InterviewLevel.senior);
      expect(type, QuestionType.hr);
    });
  });
}
