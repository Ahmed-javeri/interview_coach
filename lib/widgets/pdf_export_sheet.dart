import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/report_service.dart';

/// Bottom sheet with "Save to phone" and "Share PDF" for a generated report.
///
/// [build] is called once, on the first tap, and the bytes are reused.
Future<void> showPdfExportSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String fileName,
  required Future<Uint8List> Function() build,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1A1D29),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _PdfExportSheet(
      title: title,
      subtitle: subtitle,
      fileName: fileName,
      build: build,
    ),
  );
}

enum _Action { save, share }

class _PdfExportSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final String fileName;
  final Future<Uint8List> Function() build;

  const _PdfExportSheet({
    required this.title,
    required this.subtitle,
    required this.fileName,
    required this.build,
  });

  @override
  State<_PdfExportSheet> createState() => _PdfExportSheetState();
}

class _PdfExportSheetState extends State<_PdfExportSheet> {
  Uint8List? _bytes;
  _Action? _busy;
  String? _error;

  Future<void> _run(_Action action) async {
    if (_busy != null) return;
    setState(() {
      _busy = action;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final bytes = _bytes ??= await widget.build();
      if (action == _Action.save) {
        final saved = await ReportService.saveToDevice(bytes, widget.fileName);
        if (!saved) {
          // User closed the save dialog: keep the sheet open.
          if (mounted) setState(() => _busy = null);
          return;
        }
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Report saved as ${widget.fileName}',
              style: GoogleFonts.poppins(),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        await ReportService.share(bytes, widget.fileName);
        if (mounted) setState(() => _busy = null);
      }
    } catch (e) {
      debugPrint('PDF export failed: $e');
      if (mounted) {
        setState(() {
          _busy = null;
          _error = 'Could not create the PDF. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Color(0xFFEF4444),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        widget.subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _ExportButton(
              icon: Icons.download_rounded,
              label: 'Save to phone',
              hint: 'Choose a folder, e.g. Downloads',
              busy: _busy == _Action.save,
              enabled: _busy == null,
              primary: true,
              onTap: () => _run(_Action.save),
            ),
            const SizedBox(height: 10),
            _ExportButton(
              icon: Icons.share_rounded,
              label: 'Share PDF',
              hint: 'WhatsApp, Gmail, Drive…',
              busy: _busy == _Action.share,
              enabled: _busy == null,
              primary: false,
              onTap: () => _run(_Action.share),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final bool busy;
  final bool enabled;
  final bool primary;
  final VoidCallback onTap;

  const _ExportButton({
    required this.icon,
    required this.label,
    required this.hint,
    required this.busy,
    required this.enabled,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF7C6FF2);
    final fg = primary ? Colors.white : accent;
    return Material(
      color: primary ? accent : accent.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: busy
                    ? CircularProgressIndicator(strokeWidth: 2, color: fg)
                    : Icon(icon, color: fg, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                    Text(
                      hint,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: fg.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
