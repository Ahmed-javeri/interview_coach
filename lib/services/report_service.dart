import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/feedback_model.dart';
import 'history_service.dart';

/// Builds PDF reports of the user's interview history and saves/shares them.
class ReportService {
  static const _accent = PdfColor.fromInt(0xFF7C6FF2);
  static const _pink = PdfColor.fromInt(0xFFEC4899);
  static const _text = PdfColor.fromInt(0xFF1F2333);
  static const _muted = PdfColor.fromInt(0xFF6B7085);
  static const _line = PdfColor.fromInt(0xFFE3E5EE);
  static const _soft = PdfColor.fromInt(0xFFF4F3FE);

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  // ───────────────────────── Public API ─────────────────────────

  /// Full report: summary, per-role table and every session in detail.
  static Future<Uint8List> buildFullReport(
    List<SessionResult> sessions, {
    DateTime? now,
  }) async {
    final generated = now ?? DateTime.now();
    final stats = await HistoryService.getStats(sessions);
    final doc = await _document('InterviewAI Interview Report');
    final theme = await _pageTheme();

    doc.addPage(
      pw.MultiPage(
        pageTheme: theme,
        header: _runningHeader,
        footer: _footer,
        build: (context) => [
          _titleBlock(
            'Interview Report',
            'Generated ${_formatDate(generated)}  ·  '
                '${sessions.length} session${sessions.length == 1 ? '' : 's'}',
          ),
          pw.SizedBox(height: 16),
          _statsRow([
            ('${stats['totalSessions']}', 'Total sessions'),
            ('${stats['avgScore']}/10', 'Average score'),
            ('${stats['bestScore']}/10', 'Best score'),
            (_clean('${stats['topRole']}'), 'Most practiced'),
          ]),
          pw.SizedBox(height: 18),
          _heading('Performance by role'),
          _roleTable(sessions),
          pw.SizedBox(height: 18),
          _heading('Session details'),
          pw.SizedBox(height: 4),
          for (var i = 0; i < sessions.length; i++)
            ..._sessionWidgets(i + 1, sessions[i]),
        ],
      ),
    );
    return doc.save();
  }

  /// Report for a single session.
  static Future<Uint8List> buildSessionReport(
    SessionResult session, {
    DateTime? now,
  }) async {
    final generated = now ?? DateTime.now();
    final doc = await _document('InterviewAI Session Report');
    final theme = await _pageTheme();

    doc.addPage(
      pw.MultiPage(
        pageTheme: theme,
        header: _runningHeader,
        footer: _footer,
        build: (context) => [
          _titleBlock('Session Report', 'Generated ${_formatDate(generated)}'),
          pw.SizedBox(height: 16),
          ..._sessionWidgets(null, session),
        ],
      ),
    );
    return doc.save();
  }

  /// e.g. InterviewAI_Report_2026-12-07.pdf or
  /// InterviewAI_Flutter_Developer_2026-12-07_1405.pdf
  static String fileName({SessionResult? session, DateTime? now}) {
    String two(int n) => n.toString().padLeft(2, '0');
    if (session != null) {
      final d = session.date;
      final role = session.role
          .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
          .replaceAll(RegExp(r'_+$'), '');
      return 'InterviewAI_${role}_${d.year}-${two(d.month)}-${two(d.day)}'
          '_${two(d.hour)}${two(d.minute)}.pdf';
    }
    final d = now ?? DateTime.now();
    return 'InterviewAI_Report_${d.year}-${two(d.month)}-${two(d.day)}.pdf';
  }

  /// Opens the system "Save" dialog. Returns false if the user cancelled.
  static Future<bool> saveToDevice(Uint8List bytes, String fileName) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
      dialogTitle: 'Save report',
    );
    return uri != null;
  }

  /// Opens the share sheet (WhatsApp, Gmail, Drive…).
  static Future<void> share(Uint8List bytes, String fileName) async {
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  // ───────────────────────── Document setup ─────────────────────────

  static pw.Font? _regular;
  static pw.Font? _bold;
  static pw.MemoryImage? _logo;

  static Future<void> _loadAssets() async {
    _regular ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/Poppins-Regular.ttf'),
    );
    _bold ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/Poppins-Bold.ttf'),
    );
    if (_logo == null) {
      final data = await rootBundle.load('assets/images/logo_small.png');
      _logo = pw.MemoryImage(data.buffer.asUint8List());
    }
  }

  static Future<pw.Document> _document(String title) async {
    await _loadAssets();
    return pw.Document(
      title: title,
      author: 'InterviewAI',
      creator: 'InterviewAI',
    );
  }

  static Future<pw.PageTheme> _pageTheme() async {
    await _loadAssets();
    return pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 36),
      theme: pw.ThemeData.withFont(base: _regular, bold: _bold).copyWith(
        defaultTextStyle: pw.TextStyle(
          font: _regular,
          fontBold: _bold,
          fontSize: 10,
          color: _text,
          lineSpacing: 2,
        ),
      ),
    );
  }

  // ───────────────────────── Building blocks ─────────────────────────

  static pw.Widget _runningHeader(pw.Context context) {
    if (context.pageNumber == 1) return pw.SizedBox();
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.only(bottom: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _line)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'InterviewAI',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: _accent,
              fontSize: 9,
            ),
          ),
          pw.Text(
            'Interview Report',
            style: const pw.TextStyle(color: _muted, fontSize: 9),
          ),
        ],
      ),
    );
  }

  static pw.Widget _footer(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'InterviewAI  ·  Prep · Practice · Excel',
            style: const pw.TextStyle(color: _muted, fontSize: 8),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(color: _muted, fontSize: 8),
          ),
        ],
      ),
    );
  }

  static pw.Widget _titleBlock(String title, String subtitle) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _accent, width: 2)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Image(_logo!, width: 58, height: 58),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: _text,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(fontSize: 10, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _statsRow(List<(String, String)> items) {
    return pw.Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: pw.BoxDecoration(
                color: _soft,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    items[i].$1,
                    maxLines: 1,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: _accent,
                    ),
                  ),
                  pw.Text(
                    items[i].$2,
                    style: const pw.TextStyle(fontSize: 8, color: _muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _heading(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 14,
          fontWeight: pw.FontWeight.bold,
          color: _text,
        ),
      ),
    );
  }

  static pw.Widget _roleTable(List<SessionResult> sessions) {
    final byRole = <String, List<int>>{};
    for (final s in sessions) {
      byRole.putIfAbsent(s.role, () => []).add(s.score);
    }
    final rows = byRole.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return pw.TableHelper.fromTextArray(
      headers: ['Role', 'Sessions', 'Average', 'Best'],
      data: [
        for (final e in rows)
          [
            _clean(e.key),
            '${e.value.length}',
            '${(e.value.reduce((a, b) => a + b) / e.value.length).toStringAsFixed(1)}/10',
            '${e.value.reduce((a, b) => a > b ? a : b)}/10',
          ],
      ],
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
        fontSize: 9,
      ),
      headerDecoration: const pw.BoxDecoration(color: _accent),
      cellStyle: const pw.TextStyle(fontSize: 9),
      oddRowDecoration: const pw.BoxDecoration(color: _soft),
      cellAlignments: {
        1: pw.Alignment.center,
        2: pw.Alignment.center,
        3: pw.Alignment.center,
      },
      headerAlignments: {0: pw.Alignment.centerLeft},
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(1.2),
      },
      border: null,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    );
  }

  /// All widgets for one session. Long texts are top-level children of the
  /// MultiPage so they can continue onto the next page.
  static List<pw.Widget> _sessionWidgets(int? number, SessionResult s) {
    final color = _scoreColor(s.score);
    final question = plainText(s.question);
    // Keep the header, scores and a normal-length question together so a
    // header never sits alone at the bottom of a page. A very long question
    // stays separate so it can continue onto the next page.
    final keepQuestionWithHeader = question.split('\n').length <= 25;

    final header = <pw.Widget>[
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        // (pdf only allows rounded corners with a border on all sides)
        decoration: pw.BoxDecoration(
          color: _soft,
          border: pw.Border(left: pw.BorderSide(color: color, width: 4)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${number != null ? '#$number  ' : ''}${_clean(s.role)}',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    '${_formatDate(s.date)}  ·  ${s.level.label}  ·  ${s.type.label}',
                    style: const pw.TextStyle(fontSize: 8.5, color: _muted),
                  ),
                ],
              ),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: pw.BoxDecoration(
                color: color,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Text(
                'Score ${s.score}/10',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
      if (s.breakdown.isNotEmpty) ...[
        pw.SizedBox(height: 6),
        pw.Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final c in EvaluationResult.criteria)
              if (s.breakdown[c.key] != null)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: _line),
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Text(
                    '${c.label} ${s.breakdown[c.key]}/10',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      color: _scoreColor(s.breakdown[c.key]!),
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
          ],
        ),
      ],
      _label('Question'),
      if (keepQuestionWithHeader)
        pw.Text(
          _clean(question),
          style: const pw.TextStyle(fontSize: 10, lineSpacing: 2.5),
        ),
    ];

    return [
      pw.SizedBox(height: 10),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: header,
      ),
      if (!keepQuestionWithHeader) _paragraph(question),
      _label('Your answer'),
      _paragraph(s.answer.trim().isEmpty ? '(no answer)' : s.answer),
      if (s.summary.trim().isNotEmpty) ...[
        _label('AI feedback'),
        _paragraph(s.summary),
      ],
      if (s.strengths.isNotEmpty) ...[
        _label('Strengths', color: const PdfColor.fromInt(0xFF0E9F6E)),
        for (final item in s.strengths) _bullet(item),
      ],
      if (s.improvements.isNotEmpty) ...[
        _label('Areas to improve', color: const PdfColor.fromInt(0xFFD97706)),
        for (final item in s.improvements) _bullet(item),
      ],
      pw.SizedBox(height: 8),
      pw.Divider(color: _line, thickness: 0.8),
    ];
  }

  static pw.Widget _label(String text, {PdfColor color = _accent}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8, bottom: 2),
      child: pw.Text(
        text.toUpperCase(),
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: color,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  /// Text that can continue on the next page if it is very long.
  static pw.Widget _paragraph(String text) {
    return pw.Text(
      _clean(text),
      style: const pw.TextStyle(fontSize: 10, lineSpacing: 2.5),
      overflow: pw.TextOverflow.span,
    );
  }

  static pw.Widget _bullet(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 12,
            child: pw.Text('•', style: const pw.TextStyle(color: _pink)),
          ),
          pw.Expanded(
            child: pw.Text(
              _clean(text),
              style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 2),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Text helpers ─────────────────────────

  static PdfColor _scoreColor(int score) {
    if (score >= 8) return const PdfColor.fromInt(0xFF10B981);
    if (score >= 5) return const PdfColor.fromInt(0xFFF59E0B);
    return const PdfColor.fromInt(0xFFEF4444);
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]} ${d.year}, '
        '${two(d.hour)}:${two(d.minute)}';
  }

  /// Markdown (as the AI writes questions) to readable plain text, keeping
  /// line breaks so code stays on separate lines.
  @visibleForTesting
  static String plainText(String markdown) {
    final lines = markdown
        .split('\n')
        .where((l) => !RegExp(r'^\s*```').hasMatch(l));
    return lines
        .map(
          (l) => l
              .replaceAll('`', '')
              .replaceAll('**', '')
              .replaceAll(RegExp(r'^\s*#+\s*'), ''),
        )
        .join('\n')
        .trim();
  }

  /// Replaces characters the PDF font can't draw (arrows, check marks,
  /// emoji) with plain equivalents.
  @visibleForTesting
  static String cleanForPdf(String text) => _clean(text);

  static String _clean(String text) {
    return text
        .replaceAll('\t', '    ')
        .replaceAll(RegExp(r'[→⇒➔➜]'), '->')
        .replaceAll(RegExp(r'[←⇐]'), '<-')
        .replaceAll(RegExp(r'[✓✔☑]'), '-')
        .replaceAll(RegExp(r'[✗✘]'), 'x')
        .replaceAll(
          RegExp(
            r'[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
            unicode: true,
          ),
          '',
        );
  }
}
