import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/interview_config.dart';
import '../services/draft_service.dart';
import '../services/gemini_service.dart';
import '../services/history_service.dart';
import '../widgets/question_markdown.dart';
import 'feedback_screen.dart';

class InterviewScreen extends StatefulWidget {
  final InterviewConfig config;
  const InterviewScreen({super.key, required this.config});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen>
    with WidgetsBindingObserver {
  final TextEditingController _answerController = TextEditingController();
  String? _question;
  bool _isLoadingQuestion = true;
  bool _isEvaluating = false;
  String? _error;

  // ── Draft auto-save ──
  Timer? _draftTimer;
  bool _submitted = false;

  // ── Voice input ──
  final SpeechToText _speech = SpeechToText();
  bool _speechInitialized = false;
  bool _isListening = false;
  String? _speechLocaleId;
  String _textBeforeListening = '';

  InterviewConfig get _config => widget.config;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _answerController.addListener(_scheduleDraftSave);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draftTimer?.cancel();
    // Closing the screen keeps whatever was typed as a draft.
    if (!_submitted) _saveDraftNow();
    if (_isListening) _speech.cancel();
    _answerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      // The app may be killed in the background: save the draft right away.
      _draftTimer?.cancel();
      if (!_submitted) _saveDraftNow();
      if (_isListening) _stopListening();
    }
  }

  /// Restores an unfinished answer if there is one, otherwise loads a new
  /// question.
  Future<void> _start() async {
    final draft = await DraftService.load(_config);
    if (!mounted) return;
    if (draft != null) {
      setState(() {
        _question = draft.question;
        _isLoadingQuestion = false;
      });
      _answerController.text = draft.answer;
      _showSnack('Restored your unfinished answer.');
      return;
    }
    _loadQuestion();
  }

  // ───────────────────────── Questions ─────────────────────────

  Future<void> _loadQuestion() async {
    if (_isListening) await _stopListening();
    _draftTimer?.cancel();
    await DraftService.clear(_config);
    if (!mounted) return;

    setState(() {
      _isLoadingQuestion = true;
      _error = null;
      _question = null;
    });
    _answerController.clear();

    try {
      List<String> previous = const [];
      try {
        previous = await HistoryService.recentQuestions(_config.role);
      } catch (_) {
        // History is only used to avoid repeats; carry on without it.
      }
      final q = await GeminiService.generateQuestion(
        _config,
        previousQuestions: previous,
      );
      if (!mounted) return;
      setState(() {
        _question = q;
        _isLoadingQuestion = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _question = null;
        _error = e is AiServiceException
            ? e.message
            : 'Something went wrong while loading the question. Please try again.';
        _isLoadingQuestion = false;
      });
    }
  }

  /// "New Q": asks before throwing away an answer the user has written.
  Future<void> _onNewQuestionPressed() async {
    if (_answerController.text.trim().isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF1A1D29),
          title: Text(
            'Discard your answer?',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
          content: Text(
            'You have already written an answer. Getting a new question will delete it.',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'Keep Answer',
                style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                'New Question',
                style: GoogleFonts.poppins(color: const Color(0xFFEF4444)),
              ),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    _loadQuestion();
  }

  // ───────────────────────── Drafts ─────────────────────────

  void _scheduleDraftSave() {
    if (_submitted || _question == null) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), _saveDraftNow);
  }

  void _saveDraftNow() {
    final question = _question;
    if (question == null) return;
    DraftService.save(
      _config,
      question: question,
      answer: _answerController.text,
    );
  }

  // ───────────────────────── Voice input ─────────────────────────

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
      return;
    }

    if (!_speechInitialized) {
      bool available = false;
      try {
        available = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
        );
      } catch (_) {
        available = false;
      }
      if (!mounted) return;
      if (!available) {
        _showSnack(
          'Voice input is not available. Please allow microphone access '
          'and make sure speech recognition is installed on your device.',
          error: true,
        );
        return;
      }
      _speechInitialized = true;
      _speechLocaleId = await _pickEnglishLocale();
      if (!mounted) return;
    }

    FocusScope.of(context).unfocus();
    _textBeforeListening = _answerController.text;
    setState(() => _isListening = true);
    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          autoPunctuation: true,
          listenMode: ListenMode.dictation,
          localeId: _speechLocaleId,
          listenFor: const Duration(minutes: 3),
          pauseFor: const Duration(seconds: 6),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isListening = false);
      _showSnack('Could not start voice input. Please try again.', error: true);
    }
  }

  /// Interview answers are in English: use the device locale if it is
  /// English, otherwise any available English locale.
  Future<String?> _pickEnglishLocale() async {
    try {
      final system = await _speech.systemLocale();
      if (system != null && system.localeId.toLowerCase().startsWith('en')) {
        return system.localeId;
      }
      final locales = await _speech.locales();
      for (final preferred in ['en_US', 'en-US', 'en_GB', 'en-GB']) {
        for (final l in locales) {
          if (l.localeId == preferred) return l.localeId;
        }
      }
      for (final l in locales) {
        if (l.localeId.toLowerCase().startsWith('en')) return l.localeId;
      }
    } catch (_) {}
    return null; // fall back to the device default
  }

  Future<void> _stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    if (mounted) setState(() => _isListening = false);
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    final base = _textBeforeListening;
    final needsSpace =
        base.isNotEmpty && !base.endsWith(' ') && !base.endsWith('\n');
    final text =
        '$base${needsSpace && result.recognizedWords.isNotEmpty ? ' ' : ''}'
        '${result.recognizedWords}';
    _answerController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      setState(() => _isListening = false);
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() => _isListening = false);
    // "No match" / "speech timeout" just mean nothing was heard.
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      _showSnack("Didn't catch that. Tap the mic and try again.");
    } else if (error.permanent) {
      _showSnack('Voice input stopped (${error.errorMsg}).', error: true);
    }
  }

  // ───────────────────────── Submit ─────────────────────────

  bool get _canSubmit =>
      !_isLoadingQuestion &&
      !_isEvaluating &&
      _error == null &&
      _question != null;

  Future<void> _submitAnswer() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    if (_isListening) await _stopListening();
    if (!mounted) return;

    final question = _question!;
    final answer = _answerController.text.trim();
    if (answer.isEmpty) {
      _showSnack(
        'Your answer cannot be empty. Type or speak your response before submitting.',
      );
      return;
    }
    setState(() => _isEvaluating = true);
    try {
      final feedback = await GeminiService.evaluateAnswer(
        config: _config,
        question: question,
        answer: answer,
      );
      if (!mounted) return;
      _submitted = true;
      _draftTimer?.cancel();
      await DraftService.clear(_config);
      if (!mounted) return;
      // Replace this screen so going back from Feedback doesn't return to a
      // screen stuck in the "Evaluating..." state.
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, animation, _) => FeedbackScreen(
            config: _config,
            question: question,
            answer: answer,
            feedback: feedback,
          ),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isEvaluating = false);
      _showSnack(
        e is AiServiceException
            ? e.message
            : 'Evaluation failed. Please try again in a moment.',
        error: true,
      );
    }
  }

  void _showSnack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.poppins()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error
              ? const Color(0xFFEF4444)
              : const Color(0xFF1A1D29),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    // Shrink the question card while the keyboard is open so the column
    // doesn't overflow on small screens.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _config.role,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Text(
              _config.subtitle,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
        actions: [
          if (!_isLoadingQuestion && _error == null)
            TextButton.icon(
              onPressed: _isEvaluating ? null : _onNewQuestionPressed,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 14,
                color: Color(0xFF7C6FF2),
              ),
              label: Text(
                'New Q',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF7C6FF2),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Question Card ──
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxHeight: keyboardOpen ? 130 : 240,
                ),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1D29),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF7C6FF2).withValues(alpha: 0.25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C6FF2).withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isLoadingQuestion
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 28,
                            width: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF7C6FF2),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Generating your question...',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      )
                    : _error != null
                    ? SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Color(0xFFEF4444),
                              size: 32,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFFEF4444),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _loadQuestion,
                              child: Text(
                                'Try Again',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF7C6FF2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _Tag(
                                  icon: Icons.auto_awesome,
                                  label: 'AI Generated',
                                  color: const Color(0xFF7C6FF2),
                                ),
                                _Tag(
                                  icon: Icons.signal_cellular_alt_rounded,
                                  label: _config.level.label,
                                  color: const Color(0xFF10B981),
                                ),
                                _Tag(
                                  icon: Icons.category_rounded,
                                  label: _config.type.label,
                                  color: const Color(0xFFEC4899),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            QuestionMarkdown(data: _question!),
                          ],
                        ),
                      ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.08, end: 0),

              const SizedBox(height: 16),

              // ── Answer Label ──
              Row(
                children: [
                  const Icon(
                    Icons.edit_rounded,
                    size: 14,
                    color: Color(0xFFEC4899),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'YOUR ANSWER',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.6),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  if (_isListening)
                    Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Listening…',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeIn(duration: 600.ms),
                ],
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 10),

              // ── Answer Input + Mic ──
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1D29),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _isListening
                          ? const Color(0xFFEF4444).withValues(alpha: 0.6)
                          : const Color(0xFF2E3142),
                    ),
                  ),
                  child: Stack(
                    children: [
                      TextField(
                        controller: _answerController,
                        // Typing while dictating would be overwritten by the
                        // next speech result, so lock the field meanwhile.
                        readOnly: _isListening,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          height: 1.7,
                          color: Colors.white,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Type your answer, or tap the mic to speak it. '
                              'Be as detailed as possible for better feedback...',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.2),
                            height: 1.7,
                          ),
                          border: InputBorder.none,
                          // Extra bottom padding keeps text clear of the mic.
                          contentPadding: const EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            64,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: _MicButton(
                          listening: _isListening,
                          enabled: _canSubmit,
                          onTap: _toggleListening,
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 280.ms),

              const SizedBox(height: 14),

              // ── Submit Button ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _canSubmit ? _submitAnswer : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C6FF2),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF2E3142),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isEvaluating
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Evaluating your answer...',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Submit Answer',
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
              ).animate().fadeIn(delay: 350.ms),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Tag({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  final bool listening;
  final bool enabled;
  final VoidCallback onTap;

  const _MicButton({
    required this.listening,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = listening ? const Color(0xFFEF4444) : const Color(0xFF7C6FF2);
    Widget button = Material(
      color: enabled ? color : const Color(0xFF2E3142),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(
            listening ? Icons.stop_rounded : Icons.mic_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
    if (listening) {
      button = button
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(begin: 1, end: 1.08, duration: 700.ms);
    }
    return Tooltip(
      message: listening ? 'Stop voice input' : 'Speak your answer',
      child: button,
    );
  }
}
