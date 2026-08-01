import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import 'ai_parse_runner.dart';
import 'ai_status_views.dart';

/// The AI voice entry screen.
///
/// Speech is transcribed live to the screen. When the user stops talking the
/// recognized sentence is parsed with Gemini and the confirmation form opens.
class AiVoiceScreen extends ConsumerStatefulWidget {
  const AiVoiceScreen({super.key});

  @override
  ConsumerState<AiVoiceScreen> createState() => _AiVoiceScreenState();
}

enum _VoicePhase { idle, listening, processing, error }

class _AiVoiceScreenState extends ConsumerState<AiVoiceScreen> {
  _VoicePhase _phase = _VoicePhase.idle;
  String _transcript = '';
  String _error = '';
  bool _initializing = false;

  @override
  void dispose() {
    ref.read(speechServiceProvider).cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);
    final hasKey = ref.watch(settingsProvider).hasGeminiKey;

    return Scaffold(
      appBar: AppBar(title: Text(t('ai.voice'))),
      body: SafeArea(
        child: hasKey
            ? _buildBody(context, locale, t)
            : AiKeyMissingView(locale: locale),
      ),
    );
  }

  Widget _buildBody(BuildContext context, String locale, String Function(String) t) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_phase) {
          _VoicePhase.error => AiErrorView(
              locale: locale,
              message: _error,
              onRetry: () => setState(() => _phase = _VoicePhase.idle),
            ),
          _VoicePhase.processing => AiParsingView(locale: locale),
          _ => _buildMicColumn(context, locale, t),
        },
      ),
    );
  }

  Widget _buildMicColumn(BuildContext context, String locale, String Function(String) t) {
    final scheme = Theme.of(context).colorScheme;
    final isListening = _phase == _VoicePhase.listening;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedScale(
          scale: isListening ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: GestureDetector(
            onTap: _initializing ? null : _toggleListening,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isListening
                    ? const LinearGradient(
                        colors: [Color(0xFF7C4DFF), Color(0xFFB388FF)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF4F6BED), Color(0xFF7C4DFF)],
                      ),
                boxShadow: [
                  BoxShadow(
                    color: (isListening ? scheme.tertiary : scheme.primary)
                        .withValues(alpha: 0.4),
                    blurRadius: 28,
                    spreadRadius: isListening ? 6 : 2,
                  ),
                ],
              ),
              child: Icon(
                isListening ? Icons.stop_rounded : Icons.mic_rounded,
                color: Colors.white,
                size: 48,
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          isListening
              ? t('ai.listen')
              : _initializing
                  ? t('common.loading')
                  : t('ai.readyToListen'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Text(
            _transcript.isEmpty
                ? '“  ”'
                : '“$_transcript”',
            textAlign: TextAlign.center,
            style: _transcript.isEmpty
                ? TextStyle(color: scheme.outline, fontStyle: FontStyle.italic)
                : Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }

  Future<void> _toggleListening() async {
    final speech = ref.read(speechServiceProvider);
    if (_phase == _VoicePhase.listening) {
      await _stopAndParse(speech);
      return;
    }

    setState(() {
      _initializing = true;
      _transcript = '';
    });
    try {
      final ready = await speech.initialize();
      if (!mounted) return;
      if (!ready) {
        setState(() {
          _initializing = false;
          _phase = _VoicePhase.error;
          _error = AppStrings.t('ai.speechUnavailable', ref.read(settingsProvider).locale);
        });
        return;
      }
      await speech.start(
        onResult: (text, isFinal) {
          if (!mounted) return;
          if (_phase == _VoicePhase.listening) {
            setState(() => _transcript = text);
          }
          if (isFinal && _phase == _VoicePhase.listening) {
            _stopAndParse(speech);
          }
        },
      );
      if (mounted) {
        setState(() {
          _initializing = false;
          _phase = _VoicePhase.listening;
        });
      }
    } on UnsupportedPlatformException catch (error) {
      _fail(error.message);
    } on Exception {
      _fail(AppStrings.t('ai.speechError', ref.read(settingsProvider).locale));
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _initializing = false;
      _phase = _VoicePhase.error;
      _error = message;
    });
  }

  Future<void> _stopAndParse(dynamic speech) async {
    if (mounted) setState(() => _phase = _VoicePhase.processing);
    String text;
    try {
      text = (await speech.stop()).trim();
    } catch (_) {
      text = _transcript.trim();
    }
    await speech.cancel();
    if (!mounted) return;

    final locale = ref.read(settingsProvider).locale;
    if (text.isEmpty) {
      setState(() {
        _phase = _VoicePhase.idle;
        _transcript = '';
      });
      return;
    }
    await _parse(text, locale);
  }

  Future<void> _parse(String text, String locale) async {
    final gemini = ref.read(geminiServiceProvider);
    if (gemini == null) {
      setState(() => _phase = _VoicePhase.error);
      _error = AppStrings.t('ai.geminiKeyMissing', locale);
      return;
    }
    try {
      final parsed = await gemini.parseExpense(text);
      if (!mounted) return;
      await AiParseRunner.openConfirmation(
        context,
        ref,
        rawInput: text,
        source: AppStrings.t('ai.source.voice', locale),
        parsed: parsed,
      );
      if (mounted) {
        setState(() {
          _phase = _VoicePhase.idle;
          _transcript = '';
        });
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _phase = _VoicePhase.error;
          _error = error.message;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _phase = _VoicePhase.error;
          _error = AppStrings.t('common.error', locale);
        });
      }
    }
  }
}
