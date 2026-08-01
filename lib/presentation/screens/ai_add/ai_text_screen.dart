import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import 'ai_parse_runner.dart';
import 'ai_status_views.dart';

/// The AI text entry screen.
///
/// The user types a natural language expense, hits parse, and the result is
/// validated against the Gemini service before the confirmation form opens.
class AiTextScreen extends ConsumerStatefulWidget {
  const AiTextScreen({super.key});

  @override
  ConsumerState<AiTextScreen> createState() => _AiTextScreenState();
}

enum _ParsePhase { idle, loading, error }

class _AiTextScreenState extends ConsumerState<AiTextScreen> {
  final TextEditingController _controller = TextEditingController();
  _ParsePhase _phase = _ParsePhase.idle;
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);
    final hasKey = ref.watch(settingsProvider).hasGeminiKey;

    return Scaffold(
      appBar: AppBar(title: Text(t('ai.text'))),
      body: SafeArea(
        child: hasKey ? _buildParser(context, locale, t) : AiKeyMissingView(locale: locale),
      ),
    );
  }

  Widget _buildParser(BuildContext context, String locale, String Function(String) t) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: switch (_phase) {
                _ParsePhase.loading => AiParsingView(locale: locale),
                _ParsePhase.error => AiErrorView(
                    locale: locale,
                    message: _error,
                    onRetry: () => setState(() => _phase = _ParsePhase.idle),
                  ),
                _ParsePhase.idle => _buildInput(context, locale, t),
              },
            ),
          ),
          if (_phase == _ParsePhase.idle)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _parse(context),
                icon: const Icon(Icons.auto_awesome),
                label: Text(t('ai.parseButton')),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInput(BuildContext context, String locale, String Function(String) t) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.auto_awesome_outlined,
          size: 44,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _controller,
          autofocus: true,
          maxLines: 3,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: t('ai.textHint'),
            hintStyle: const TextStyle(fontSize: 14),
          ),
          onSubmitted: (_) => _parse(context),
        ),
      ],
    );
  }

  Future<void> _parse(BuildContext context) async {
    final locale = ref.read(settingsProvider).locale;
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final gemini = ref.read(geminiServiceProvider);
    if (gemini == null) {
      setState(() => _phase = _ParsePhase.error);
      _error = AppStrings.t('ai.geminiKeyMissing', locale);
      return;
    }

    setState(() => _phase = _ParsePhase.loading);
    try {
      final parsed = await gemini.parseExpense(text);
      if (!context.mounted) return;
      await AiParseRunner.openConfirmation(
        context,
        ref,
        rawInput: text,
        source: AppStrings.t('ai.source.text', locale),
        parsed: parsed,
      );
      if (mounted) setState(() => _phase = _ParsePhase.idle);
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _phase = _ParsePhase.error;
          _error = error.message;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _phase = _ParsePhase.error;
          _error = AppStrings.t('common.error', locale);
        });
      }
    }
  }
}
