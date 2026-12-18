import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/interview_config.dart';

/// An unfinished answer, kept so it survives the app being closed.
class AnswerDraft {
  final String question;
  final String answer;
  final DateTime savedAt;

  const AnswerDraft({
    required this.question,
    required this.answer,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
    'question': question,
    'answer': answer,
    'savedAt': savedAt.toIso8601String(),
  };

  static AnswerDraft? fromJson(dynamic json) {
    if (json is! Map) return null;
    final question = json['question'];
    final answer = json['answer'];
    if (question is! String || question.isEmpty) return null;
    if (answer is! String || answer.trim().isEmpty) return null;
    return AnswerDraft(
      question: question,
      answer: answer,
      savedAt: DateTime.tryParse('${json['savedAt']}') ?? DateTime.now(),
    );
  }
}

/// Stores one draft per interview configuration (role + level + type).
class DraftService {
  static const String _prefix = 'draft_';

  static String _key(InterviewConfig config) => '$_prefix${config.storageKey}';

  static Future<AnswerDraft?> load(InterviewConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(config));
      if (raw == null) return null;
      return AnswerDraft.fromJson(jsonDecode(raw));
    } catch (e) {
      debugPrint('DraftService: could not load draft — $e');
      return null;
    }
  }

  /// Saves the draft, or clears it if [answer] is empty.
  static Future<void> save(
    InterviewConfig config, {
    required String question,
    required String answer,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (answer.trim().isEmpty) {
        await prefs.remove(_key(config));
        return;
      }
      final draft = AnswerDraft(
        question: question,
        answer: answer,
        savedAt: DateTime.now(),
      );
      await prefs.setString(_key(config), jsonEncode(draft.toJson()));
    } catch (e) {
      debugPrint('DraftService: could not save draft — $e');
    }
  }

  static Future<void> clear(InterviewConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(config));
    } catch (e) {
      debugPrint('DraftService: could not clear draft — $e');
    }
  }
}

/// Remembers the level and question type the user picked last time.
class InterviewPreferences {
  static const String _levelKey = 'last_level';
  static const String _typeKey = 'last_type';

  static Future<(InterviewLevel, QuestionType)> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        InterviewLevel.fromName(prefs.getString(_levelKey)),
        QuestionType.fromName(prefs.getString(_typeKey)),
      );
    } catch (_) {
      return (InterviewLevel.mid, QuestionType.technical);
    }
  }

  static Future<void> save(InterviewLevel level, QuestionType type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_levelKey, level.name);
      await prefs.setString(_typeKey, type.name);
    } catch (e) {
      debugPrint('InterviewPreferences: could not save — $e');
    }
  }
}
