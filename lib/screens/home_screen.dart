import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/interview_config.dart';
import '../services/draft_service.dart';
import '../widgets/interview_setup_sheet.dart';
import 'interview_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Map<String, dynamic>> roles = [
    {
      'title': 'Flutter Dev',
      'subtitle': 'Dart',
      'icon': Icons.phone_android_rounded,
      'color': const Color(0xFF7C6FF2),
      'bg': const Color(0xFF1E1B4B),
      'fullTitle': 'Flutter Developer',
    },
    {
      'title': 'React Dev',
      'subtitle': 'JavaScript',
      'icon': Icons.code_rounded,
      'color': const Color(0xFF06B6D4),
      'bg': const Color(0xFF0C2A36),
      'fullTitle': 'React Developer',
    },
    {
      'title': 'Python Dev',
      'subtitle': 'Python',
      'icon': Icons.terminal_rounded,
      'color': const Color(0xFF10B981),
      'bg': const Color(0xFF0A2E22),
      'fullTitle': 'Python Developer',
    },
    {
      'title': 'Data Analyst',
      'subtitle': 'SQL + Pandas',
      'icon': Icons.bar_chart_rounded,
      'color': const Color(0xFFF59E0B),
      'bg': const Color(0xFF2D1F07),
      'fullTitle': 'Data Analyst',
    },
    {
      'title': 'UI/UX',
      'subtitle': 'Design',
      'icon': Icons.palette_rounded,
      'color': const Color(0xFFEC4899),
      'bg': const Color(0xFF2D0A1E),
      'fullTitle': 'UI/UX Designer',
    },
    {
      'title': 'Backend Eng',
      'subtitle': 'APIs + DBs',
      'icon': Icons.dns_rounded,
      'color': const Color(0xFFEF4444),
      'bg': const Color(0xFF2D0A0A),
      'fullTitle': 'Backend Engineer',
    },
    {
      'title': 'DevOps',
      'subtitle': 'Cloud + CI/CD',
      'icon': Icons.cloud_rounded,
      'color': const Color(0xFF8B5CF6),
      'bg': const Color(0xFF1E0A36),
      'fullTitle': 'DevOps Engineer',
    },
    {
      'title': 'AI/ML Eng',
      'subtitle': 'Models + Data',
      'icon': Icons.psychology_rounded,
      'color': const Color(0xFFFF6B6B),
      'bg': const Color(0xFF2D1010),
      'fullTitle': 'AI/ML Engineer',
    },
  ];

  /// Guards against double taps opening two sheets/screens at once.
  bool _busy = false;

  Future<void> _startInterview(Map<String, dynamic> role) async {
    if (_busy) return;
    _busy = true;
    try {
      final (lastLevel, lastType) = await InterviewPreferences.load();
      if (!mounted) return;

      final config = await showModalBottomSheet<InterviewConfig>(
        context: context,
        backgroundColor: const Color(0xFF1A1D29),
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => InterviewSetupSheet(
          role: role['fullTitle'] as String,
          accent: role['color'] as Color,
          initialLevel: lastLevel,
          initialType: lastType,
        ),
      );
      if (config == null || !mounted) return;
      await InterviewPreferences.save(config.level, config.type);
      if (!mounted) return;

      await Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, animation, _) => InterviewScreen(config: config),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> _openHistory() async {
    if (_busy) return;
    _busy = true;
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HistoryScreen()),
      );
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Row: Badge + History Icon ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C6FF2).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF7C6FF2).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome,
                            size: 12, color: Color(0xFF7C6FF2)),
                        const SizedBox(width: 5),
                        Text(
                          'AI-Powered Interview Coach',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF7C6FF2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _openHistory,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1D29),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              const Color(0xFF7C6FF2).withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Icon(Icons.history_rounded,
                          color: Color(0xFF7C6FF2), size: 20),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2, end: 0),

              const SizedBox(height: 20),

              // ── Title ──
              Text(
                'Master Your\nDream Job',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.2,
                ),
              ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),

              const SizedBox(height: 6),

              Text(
                'AI-powered coaching that adapts to your career goals.',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.45),
                  height: 1.5,
                ),
              ).animate().fadeIn(delay: 180.ms),

              const SizedBox(height: 20),

              // ── Stats Row ──
              Row(
                children: [
                  _StatChip(
                    icon: Icons.quiz_rounded,
                    value: '300+',
                    label: 'Questions',
                    color: const Color(0xFF7C6FF2),
                  ),
                  const SizedBox(width: 10),
                  _StatChip(
                    icon: Icons.work_rounded,
                    value: '8',
                    label: 'Job Roles',
                    color: const Color(0xFFEC4899),
                  ),
                  const SizedBox(width: 10),
                  _StatChip(
                    icon: Icons.bolt_rounded,
                    value: 'Live',
                    label: 'AI Feedback',
                    color: const Color(0xFF10B981),
                  ),
                ],
              ).animate().fadeIn(delay: 260.ms).slideY(begin: 0.1, end: 0),

              const SizedBox(height: 28),

              // ── Section Label ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Choose Your Role',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '${roles.length} available',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF7C6FF2),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 320.ms),

              const SizedBox(height: 14),

              // ── Role Grid ──
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: roles.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: size.width > 600 ? 4 : 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.1,
                ),
                itemBuilder: (context, index) {
                  final role = roles[index];
                  return _RoleCard(
                    role: role,
                    index: index,
                    onTap: () => _startInterview(role),
                  );
                },
              ),

              const SizedBox(height: 24),

              // ── CTA Banner ──
              GestureDetector(
                onTap: () => _startInterview(roles[0]),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C6FF2), Color(0xFF9F6EF5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7C6FF2).withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start Mock Interview',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Practice with AI-powered questions',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: Colors.white, size: 14),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1, end: 0),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Stat Chip ──
class _StatChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D29),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Role Card ──
class _RoleCard extends StatefulWidget {
  final Map<String, dynamic> role;
  final int index;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.index,
    required this.onTap,
  });

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.role['color'] as Color;
    final bg = (widget.role['bg'] as Color?) ?? const Color(0xFF1A1D29);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.role['icon'] as IconData,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.role['title'],
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                widget.role['subtitle'],
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        )
            .animate()
            .fadeIn(
              delay: Duration(milliseconds: 300 + (widget.index * 50)),
              duration: 300.ms,
            )
            .scale(
              begin: const Offset(0.85, 0.85),
              end: const Offset(1, 1),
              delay: Duration(milliseconds: 300 + (widget.index * 50)),
              duration: 300.ms,
              curve: Curves.easeOutBack,
            ),
      ),
    );
  }
}