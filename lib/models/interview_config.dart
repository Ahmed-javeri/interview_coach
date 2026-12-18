/// Seniority level the questions and evaluation are pitched at.
enum InterviewLevel {
  junior(
    'Junior',
    '0–2 yrs',
    'a junior (0–2 years of experience) candidate. Focus on fundamentals and core concepts',
  ),
  mid(
    'Mid-level',
    '2–5 yrs',
    'a mid-level (2–5 years of experience) candidate. Focus on practical, real-world application',
  ),
  senior(
    'Senior',
    '5+ yrs',
    'a senior (5+ years of experience) candidate. Focus on architecture, trade-offs, scalability and leadership',
  );

  final String label;
  final String experience;
  final String promptDescription;

  const InterviewLevel(this.label, this.experience, this.promptDescription);

  static InterviewLevel fromName(String? name) => InterviewLevel.values
      .firstWhere((e) => e.name == name, orElse: () => InterviewLevel.mid);
}

/// Kind of interview question to ask.
enum QuestionType {
  technical('Technical', 'Concepts, code & problem solving'),
  behavioral('Behavioral', '"Tell me about a time…" (STAR)'),
  hr('HR', 'Motivation, goals, strengths & fit');

  final String label;
  final String description;

  const QuestionType(this.label, this.description);

  static QuestionType fromName(String? name) => QuestionType.values.firstWhere(
    (e) => e.name == name,
    orElse: () => QuestionType.technical,
  );
}

/// Everything that defines what kind of interview is being practised.
class InterviewConfig {
  final String role;
  final InterviewLevel level;
  final QuestionType type;

  const InterviewConfig({
    required this.role,
    this.level = InterviewLevel.mid,
    this.type = QuestionType.technical,
  });

  /// Short label such as "Mid-level · Technical".
  String get subtitle => '${level.label} · ${type.label}';

  /// Stable key used for storing drafts per configuration.
  String get storageKey => '$role|${level.name}|${type.name}';
}
