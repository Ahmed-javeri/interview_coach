import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/history_service.dart';
import '../services/report_service.dart';
import '../widgets/pdf_export_sheet.dart';
import '../widgets/question_markdown.dart';
import 'interview_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SessionResult> _sessions = [];
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final sessions = await HistoryService.getSessions();
    final stats = await HistoryService.getStats(sessions);
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _stats = stats;
      _loading = false;
    });
  }

  Color _scoreColor(int score) {
    if (score >= 8) return const Color(0xFF10B981);
    if (score >= 5) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _exportFullReport() {
    final sessions = List<SessionResult>.of(_sessions);
    final count = sessions.length;
    showPdfExportSheet(
      context,
      title: 'Full Interview Report',
      subtitle: '$count session${count == 1 ? '' : 's'} · stats + every answer',
      fileName: ReportService.fileName(),
      build: () => ReportService.buildFullReport(sessions),
    );
  }

  void _exportSession(SessionResult session) {
    showPdfExportSheet(
      context,
      title: 'Session Report',
      subtitle: '${session.role} · ${session.config.subtitle}',
      fileName: ReportService.fileName(session: session),
      build: () => ReportService.buildSessionReport(session),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Interview History',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          if (_sessions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_rounded,
                  color: Colors.white, size: 20),
              tooltip: 'Download report (PDF)',
              onPressed: _exportFullReport,
            ),
          if (_sessions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: Color(0xFFEF4444), size: 20),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: const Color(0xFF1A1D29),
                    title: Text('Clear History?',
                        style: GoogleFonts.poppins(color: Colors.white)),
                    content: Text(
                        'All of your interview history will be permanently deleted.',
                        style: GoogleFonts.poppins(
                            color: Colors.white.withValues(alpha: 0.6))),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text('Cancel',
                            style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.5))),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text('Delete',
                            style: GoogleFonts.poppins(
                                color: const Color(0xFFEF4444))),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await HistoryService.clearHistory();
                  _loadData();
                }
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF7C6FF2)))
          : _sessions.isEmpty
              ? _buildEmpty()
              : _buildContent(),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D29),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.history_rounded,
                size: 48, color: Color(0xFF7C6FF2)),
          ),
          const SizedBox(height: 20),
          Text(
            'No interviews yet!',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete your first mock interview\nto see your history here.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.4),
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C6FF2),
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: Text('Start Interview',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
        ],
      ).animate().fadeIn(duration: 500.ms).scale(
          begin: const Offset(0.9, 0.9), end: const Offset(1, 1)),
    );
  }

  Widget _buildContent() {
    final totalSessions = _stats['totalSessions'] ?? 0;
    final avgScore = _stats['avgScore'] ?? 0.0;
    final bestScore = _stats['bestScore'] ?? 0;
    final topRole = _stats['topRole'] ?? 'N/A';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Stats Cards ──
          Row(
            children: [
              _StatBox(
                value: '$totalSessions',
                label: 'Total',
                icon: Icons.history_rounded,
                color: const Color(0xFF7C6FF2),
              ),
              const SizedBox(width: 10),
              _StatBox(
                value: '$avgScore',
                label: 'Avg Score',
                icon: Icons.star_rounded,
                color: const Color(0xFFF59E0B),
              ),
              const SizedBox(width: 10),
              _StatBox(
                value: '$bestScore',
                label: 'Best',
                icon: Icons.emoji_events_rounded,
                color: const Color(0xFF10B981),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms),

          const SizedBox(height: 14),

          // Top role banner
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D29),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded,
                    size: 18, color: Color(0xFFEC4899)),
                const SizedBox(width: 10),
                Text(
                  'Most Practiced: ',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
                Text(
                  topRole,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFEC4899),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms),

          const SizedBox(height: 20),

          // ── Sessions label ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Sessions',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_sessions.length} total',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFF7C6FF2),
                ),
              ),
            ],
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 12),

          // ── Session Cards ──
          ...List.generate(_sessions.length, (index) {
            final session = _sessions[index];
            final color = _scoreColor(session.score);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: const Color(0xFF1A1D29),
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (_) => DraggableScrollableSheet(
                      initialChildSize: 0.6,
                      minChildSize: 0.4,
                      maxChildSize: 0.92,
                      expand: false,
                      builder: (_, scrollController) =>
                          SingleChildScrollView(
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
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session.role,
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        session.config.subtitle,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: Colors.white
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${session.score}/10',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text('Question',
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7C6FF2))),
                            const SizedBox(height: 6),
                            QuestionMarkdown(
                              data: session.question,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 14),
                            Text('Your Answer',
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7C6FF2))),
                            const SizedBox(height: 6),
                            Text(session.answer,
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    height: 1.6,
                                    color:
                                        Colors.white.withValues(alpha: 0.7))),
                            const SizedBox(height: 14),
                            Text('AI Feedback',
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7C6FF2))),
                            const SizedBox(height: 6),
                            Text(session.summary,
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    height: 1.6,
                                    color:
                                        Colors.white.withValues(alpha: 0.7))),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => InterviewScreen(
                                          config: session.config),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF7C6FF2),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(14)),
                                  elevation: 0,
                                ),
                                child: Text('Practice This Role Again',
                                    style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _exportSession(session),
                                icon: const Icon(
                                    Icons.picture_as_pdf_rounded,
                                    size: 18),
                                label: Text('Download PDF',
                                    style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF7C6FF2),
                                  side: const BorderSide(
                                      color: Color(0xFF2E3142)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1D29),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: color.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            '${session.score}',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.role,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              QuestionMarkdown.plainPreview(session.question),
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    size: 11,
                                    color: Color(0xFF7C6FF2)),
                                const SizedBox(width: 4),
                                Text(
                                  _timeAgo(session.date),
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: const Color(0xFF7C6FF2),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEC4899)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    session.config.subtitle,
                                    style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      color: const Color(0xFFEC4899),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: Color(0xFF7C6FF2), size: 20),
                    ],
                  ),
                ),
              )
                  .animate()
                  .fadeIn(
                    delay: Duration(milliseconds: 250 + (index * 60)),
                    duration: 300.ms,
                  )
                  .slideX(begin: 0.1, end: 0),
            );
          }),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatBox({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D29),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.4))),
          ],
        ),
      ),
    );
  }
}