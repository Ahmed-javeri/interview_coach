import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:google_fonts/google_fonts.dart';

/// Renders AI-generated text that may contain markdown (code blocks,
/// `inline code`, **bold**, lists) in the app's dark style.
class QuestionMarkdown extends StatelessWidget {
  final String data;
  final double fontSize;
  final Color color;
  final FontWeight fontWeight;

  const QuestionMarkdown({
    super.key,
    required this.data,
    this.fontSize = 14,
    this.color = Colors.white,
    this.fontWeight = FontWeight.w500,
  });

  @override
  Widget build(BuildContext context) {
    final body = GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.6,
      color: color,
    );
    final code = GoogleFonts.jetBrainsMono(
      fontSize: fontSize - 1.5,
      height: 1.5,
      color: const Color(0xFFE2E8F0),
      backgroundColor: Colors.transparent,
    );

    return MarkdownBody(
      data: data,
      // Code blocks use [code] as-is (no highlight background); inline code
      // uses the styleSheet's `code` style below.
      syntaxHighlighter: _PlainCodeHighlighter(code),
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: body,
        listBullet: body,
        strong: body.copyWith(fontWeight: FontWeight.w700),
        em: body.copyWith(fontStyle: FontStyle.italic),
        h1: body.copyWith(fontSize: fontSize + 2, fontWeight: FontWeight.w700),
        h2: body.copyWith(fontSize: fontSize + 1, fontWeight: FontWeight.w700),
        h3: body.copyWith(fontWeight: FontWeight.w700),
        code: code.copyWith(
          color: const Color(0xFFC4B5FD),
          backgroundColor: const Color(0xFF7C6FF2).withValues(alpha: 0.15),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        codeblockDecoration: BoxDecoration(
          color: const Color(0xFF0F1117),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2E3142)),
        ),
        blockSpacing: 10,
      ),
    );
  }

  /// One-line plain-text version of [markdown] for previews (history list).
  static String plainPreview(String markdown) {
    return markdown
        .replaceAll(RegExp(r'```[a-zA-Z]*'), ' ')
        .replaceAll(RegExp(r'[`*#>]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

class _PlainCodeHighlighter extends SyntaxHighlighter {
  final TextStyle style;
  _PlainCodeHighlighter(this.style);

  @override
  TextSpan format(String source) => TextSpan(text: source, style: style);
}
