import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/interview_config.dart';

/// Bottom sheet where the user picks the level and question type for a role.
/// Pops with the chosen [InterviewConfig], or null if dismissed.
class InterviewSetupSheet extends StatefulWidget {
  final String role;
  final Color accent;
  final InterviewLevel initialLevel;
  final QuestionType initialType;

  const InterviewSetupSheet({
    super.key,
    required this.role,
    required this.accent,
    required this.initialLevel,
    required this.initialType,
  });

  @override
  State<InterviewSetupSheet> createState() => _InterviewSetupSheetState();
}

class _InterviewSetupSheetState extends State<InterviewSetupSheet> {
  late InterviewLevel _level = widget.initialLevel;
  late QuestionType _type = widget.initialType;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 18),
            Text(
              widget.role,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Set up your mock interview',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(height: 20),
            _label('EXPERIENCE LEVEL'),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final level in InterviewLevel.values) ...[
                  if (level != InterviewLevel.values.first)
                    const SizedBox(width: 8),
                  Expanded(
                    child: _OptionTile(
                      title: level.label,
                      subtitle: level.experience,
                      selected: _level == level,
                      accent: accent,
                      onTap: () => setState(() => _level = level),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            _label('QUESTION TYPE'),
            const SizedBox(height: 10),
            for (final type in QuestionType.values) ...[
              _OptionTile(
                title: type.label,
                subtitle: type.description,
                selected: _type == type,
                accent: accent,
                horizontal: true,
                onTap: () => setState(() => _type = type),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(
                  context,
                  InterviewConfig(
                    role: widget.role,
                    level: _level,
                    type: _type,
                  ),
                ),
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
                      'Start Interview',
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: GoogleFonts.poppins(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Colors.white.withValues(alpha: 0.6),
      letterSpacing: 1.2,
    ),
  );
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final bool horizontal;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.poppins(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : Colors.white.withValues(alpha: 0.8),
      ),
    );
    final subtitleText = Text(
      subtitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.poppins(
        fontSize: 11,
        color: Colors.white.withValues(alpha: 0.45),
      ),
    );

    return Material(
      color: selected
          ? accent.withValues(alpha: 0.15)
          : const Color(0xFF0F1117),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? accent : const Color(0xFF2E3142),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: horizontal
              ? Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [titleText, subtitleText],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 20,
                      color: selected
                          ? accent
                          : Colors.white.withValues(alpha: 0.3),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleText, subtitleText],
                ),
        ),
      ),
    );
  }
}
