import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/feedback_model.dart';
import '../models/interview_config.dart';
import '../services/history_service.dart';
import '../services/report_service.dart';
import '../widgets/pdf_export_sheet.dart';
import '../widgets/question_markdown.dart';
import 'interview_screen.dart';

class FeedbackScreen extends StatefulWidget {
  final InterviewConfig config;
  final String question;
  final String answer;
  final EvaluationResult feedback;

  const FeedbackScreen({
    super.key,
    required this.config,
    required this.question,
    required this.answer,
    required this.feedback,
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  String get _role => widget.config.role;

  /// This session, as saved to history (and used for the PDF report).
  late final SessionResult _session;

  @override
  void initState() {
    super.initState();
    final f = widget.feedback;
    _session = SessionResult(
      role: _role,
      question: widget.question,
      answer: widget.answer,
      score: f.score,
      summary: f.summary,
      strengths: f.strengths,
      improvements: f.improvements,
      date: DateTime.now(),
      level: widget.config.level,
      type: widget.config.type,
      breakdown: f.breakdown,
    );
    _saveSession();
  }

  void _exportPdf() {
    showPdfExportSheet(
      context,
      title: 'Session Report',
      subtitle: '$_role · ${widget.config.subtitle}',
      fileName: ReportService.fileName(session: _session),
      build: () => ReportService.buildSessionReport(_session),
    );
  }

  Future<void> _saveSession() async {
    // Local save
    try {
      await HistoryService.saveSession(_session);
    } catch (e) {
      debugPrint('Failed to save session locally: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not save this session to your history.',
              style: GoogleFonts.poppins(),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _copyFeedback() async {
    final f = widget.feedback;
    final buffer = StringBuffer()
      ..writeln('InterviewAI — $_role (${widget.config.subtitle})')
      ..writeln('Score: ${f.score}/10');
    for (final c in EvaluationResult.criteria) {
      final v = f.breakdown[c.key];
      if (v != null) buffer.writeln('${c.label}: $v/10');
    }
    buffer
      ..writeln()
      ..writeln('Question: ${widget.question}')
      ..writeln()
      ..writeln(f.summary);
    if (f.strengths.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Strengths:');
      for (final s in f.strengths) {
        buffer.writeln('• $s');
      }
    }
    if (f.improvements.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Areas to improve:');
      for (final s in f.improvements) {
        buffer.writeln('• $s');
      }
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Feedback copied to clipboard',
          style: GoogleFonts.poppins(),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 8) return const Color(0xFF10B981);
    if (score >= 5) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _scoreLabel(int score) {
    if (score >= 8) return 'Excellent!';
    if (score >= 5) return 'Good Effort!';
    return 'Keep Practicing!';
  }

  String _scoreEmoji(int score) {
    if (score >= 8) return '🎉';
    if (score >= 5) return '👍';
    return '💪';
  }

  @override
  Widget build(BuildContext context) {
    final int score = widget.feedback.score;
    final String summary = widget.feedback.summary;
    final List<String> strengths = widget.feedback.strengths;
    final List<String> improvements = widget.feedback.improvements;
    final Color scoreColor = _scoreColor(score);

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
        ),
        title: Text(
          'AI Evaluation',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Colors.white,
              size: 20,
            ),
            tooltip: 'Download PDF',
            onPressed: _exportPdf,
          ),
          IconButton(
            icon: const Icon(Icons.copy_rounded, color: Colors.white, size: 20),
            tooltip: 'Copy feedback',
            onPressed: _copyFeedback,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Score Hero Card ──
              Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1D29),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: scoreColor.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: scoreColor.withValues(alpha: 0.1),
                          blurRadius: 30,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          _scoreEmoji(score),
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '$score',
                              style: GoogleFonts.poppins(
                                fontSize: 64,
                                fontWeight: FontWeight.w700,
                                color: scoreColor,
                                height: 1,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                '/10',
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scoreColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: scoreColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            _scoreLabel(score),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: scoreColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: score / 10,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.08,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              scoreColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          summary,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.6),
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 500.ms)
                  .scale(
                    begin: const Offset(0.92, 0.92),
                    end: const Offset(1, 1),
                    curve: Curves.easeOutBack,
                  ),

              const SizedBox(height: 14),

              // ── Interview Info Row ──
              Row(
                children: [
                  _MiniStat(
                    label: 'Level',
                    value: widget.config.level.label,
                    color: const Color(0xFF10B981),
                  ),
                  const SizedBox(width: 10),
                  _MiniStat(
                    label: 'Type',
                    value: widget.config.type.label,
                    color: const Color(0xFFEC4899),
                  ),
                  const SizedBox(width: 10),
                  _MiniStat(
                    label: 'Role',
                    value: _role.split(' ').first,
                    color: const Color(0xFF7C6FF2),
                  ),
                ],
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),

              // ── Score Breakdown (real per-area scores from the AI) ──
              if (widget.feedback.breakdown.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionLabel(
                  icon: Icons.insights_rounded,
                  label: 'Score Breakdown',
                  color: const Color(0xFF7C6FF2),
                ).animate().fadeIn(delay: 220.ms),
                const SizedBox(height: 10),
                _InfoCard(
                  child: Column(
                    children: [
                      for (final c in EvaluationResult.criteria)
                        if (widget.feedback.breakdown[c.key] != null)
                          _BreakdownBar(
                            label: c.label,
                            value: widget.feedback.breakdown[c.key]!,
                            color: _scoreColor(
                              widget.feedback.breakdown[c.key]!,
                            ),
                          ),
                    ],
                  ),
                ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.1, end: 0),
              ],

              const SizedBox(height: 16),

              // ── Question ──
              _SectionLabel(
                icon: Icons.quiz_rounded,
                label: 'Question Asked',
                color: const Color(0xFF7C6FF2),
              ).animate().fadeIn(delay: 250.ms),
              const SizedBox(height: 10),
              _InfoCard(
                child: QuestionMarkdown(
                  data: widget.question,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ).animate().fadeIn(delay: 280.ms),

              const SizedBox(height: 16),

              // ── Detailed Analysis ──
              _SectionLabel(
                icon: Icons.analytics_rounded,
                label: 'Detailed Analysis',
                color: const Color(0xFF7C6FF2),
              ).animate().fadeIn(delay: 320.ms),
              const SizedBox(height: 10),

              // Strengths
              if (strengths.isNotEmpty)
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF10B981,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: Color(0xFF10B981),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Strengths',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...strengths.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '✓ ',
                                style: TextStyle(
                                  color: Color(0xFF10B981),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  s.toString(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 360.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 10),

              // Improvements
              if (improvements.isNotEmpty)
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFF59E0B,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.trending_up_rounded,
                              size: 14,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Areas to Improve',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...improvements.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '→ ',
                                style: TextStyle(
                                  color: Color(0xFFF59E0B),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  s.toString(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 420.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 24),

              // ── Suggested Improvement Banner ──
              if (improvements.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C6FF2).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF7C6FF2).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: Color(0xFF7C6FF2),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Suggested Improvement',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF7C6FF2),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              improvements.first.toString(),
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                height: 1.5,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 460.ms),

              const SizedBox(height: 24),

              // ── Next Question ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (_, animation, _) =>
                            InterviewScreen(config: widget.config),
                        transitionsBuilder: (_, animation, _, child) =>
                            FadeTransition(opacity: animation, child: child),
                        transitionDuration: const Duration(milliseconds: 300),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C6FF2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Next Question',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 500.ms),

              const SizedBox(height: 10),

              // ── Review My Answer ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: const Color(0xFF1A1D29),
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      builder: (_) => DraggableScrollableSheet(
                        initialChildSize: 0.5,
                        minChildSize: 0.3,
                        maxChildSize: 0.85,
                        expand: false,
                        builder: (_, scrollController) => SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Your Answer',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.answer,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  height: 1.7,
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF2E3142)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Review My Answer',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 550.ms),

              const SizedBox(height: 10),

              // ── Back to Dashboard ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () =>
                      Navigator.popUntil(context, (r) => r.isFirst),
                  child: Text(
                    'Back to Dashboard',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF7C6FF2),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 600.ms),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _BreakdownBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value / 10),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
            child: Text(
              '$value/10',
              textAlign: TextAlign.right,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D29),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _SectionLabel({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;
  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D29),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2E3142)),
      ),
      child: child,
    );
  }
}
