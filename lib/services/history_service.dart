import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/feedback_model.dart';
import '../models/interview_config.dart';

class SessionResult {
  final String role;
  final String question;
  final String answer;
  final int score;
  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final DateTime date;
  final InterviewLevel level;
  final QuestionType type;
  final Map<String, int> breakdown;

  SessionResult({
    required this.role,
    required this.question,
    required this.answer,
    required this.score,
    required this.summary,
    required this.strengths,
    required this.improvements,
    required this.date,
    this.level = InterviewLevel.mid,
    this.type = QuestionType.technical,
    this.breakdown = const {},
  });

  InterviewConfig get config =>
      InterviewConfig(role: role, level: level, type: type);

  Map<String, dynamic> toJson() => {
    'role': role,
    'question': question,
    'answer': answer,
    'score': score,
    'summary': summary,
    'strengths': strengths,
    'improvements': improvements,
    'date': date.toIso8601String(),
    'level': level.name,
    'type': type.name,
    'breakdown': breakdown,
  };

  factory SessionResult.fromJson(Map<String, dynamic> json) => SessionResult(
    role: (json['role'] ?? 'Unknown').toString(),
    question: (json['question'] ?? '').toString(),
    answer: (json['answer'] ?? '').toString(),
    score: EvaluationResult.parseScore(json['score']),
    summary: (json['summary'] ?? '').toString(),
    strengths: EvaluationResult.parseStringList(json['strengths']),
    improvements: EvaluationResult.parseStringList(json['improvements']),
    date:
        DateTime.tryParse(json['date']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    // Sessions saved before levels/types existed default to Mid / Technical.
    level: InterviewLevel.fromName(json['level']?.toString()),
    type: QuestionType.fromName(json['type']?.toString()),
    breakdown: EvaluationResult.parseBreakdown(json['breakdown']),
  );
}

class HistoryService {
  static const String _key = 'interview_sessions';

  // Save new session
  static Future<void> saveSession(SessionResult session) async {
    final prefs = await SharedPreferences.getInstance();
    final List<SessionResult> existing = await getSessions();
    existing.insert(0, session); // newest first

    // Max 50 sessions rakhenge
    final trimmed = existing.take(50).toList();

    final encoded = trimmed.map((s) => jsonEncode(s.toJson())).toList();
    await prefs.setStringList(_key, encoded);
  }

  // Get all sessions
  static Future<List<SessionResult>> getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? encoded = prefs.getStringList(_key);
    if (encoded == null || encoded.isEmpty) return [];

    // Skip (rather than crash on) any entry that can't be decoded, so one
    // corrupted record can't break history loading or future saves.
    final sessions = <SessionResult>[];
    for (final s in encoded) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          sessions.add(SessionResult.fromJson(decoded));
        }
      } catch (e) {
        debugPrint('HistoryService: skipping unreadable session — $e');
      }
    }
    return sessions;
  }

  /// Most recent questions asked for [role], newest first. Used so the AI
  /// doesn't repeat questions the user has already answered.
  static Future<List<String>> recentQuestions(
    String role, {
    int limit = 15,
  }) async {
    final sessions = await getSessions();
    return sessions
        .where((s) => s.role == role && s.question.isNotEmpty)
        .map((s) => s.question)
        .take(limit)
        .toList();
  }

  // Get stats (pass [sessions] if already loaded to avoid a second read)
  static Future<Map<String, dynamic>> getStats([
    List<SessionResult>? sessions,
  ]) async {
    sessions ??= await getSessions();
    if (sessions.isEmpty) {
      return {
        'totalSessions': 0,
        'avgScore': 0.0,
        'bestScore': 0,
        'topRole': 'N/A',
      };
    }

    final avgScore =
        sessions.map((s) => s.score).reduce((a, b) => a + b) / sessions.length;
    final bestScore = sessions
        .map((s) => s.score)
        .reduce((a, b) => a > b ? a : b);

    // Most practiced role
    final roleCount = <String, int>{};
    for (final s in sessions) {
      roleCount[s.role] = (roleCount[s.role] ?? 0) + 1;
    }
    final topRole = roleCount.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    return {
      'totalSessions': sessions.length,
      'avgScore': double.parse(avgScore.toStringAsFixed(1)),
      'bestScore': bestScore,
      'topRole': topRole,
    };
  }

  // Clear all history
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
