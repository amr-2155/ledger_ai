import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../providers/app_providers.dart';
import '../../providers/settings_provider.dart';
import 'ai_parse_runner.dart';
import 'ai_status_views.dart';

/// The AI receipt scanning screen.
///
/// The user either takes a receipt photo with the in-app camera or picks an
/// image from the gallery. The image is OCR'd with ML Kit, the extracted text
/// is parsed with Gemini and the confirmation form opens.
class AiReceiptScreen extends ConsumerStatefulWidget {
  const AiReceiptScreen({super.key});

  @override
  ConsumerState<AiReceiptScreen> createState() => _AiReceiptScreenState();
}

enum _ReceiptPhase { idle, ocr, parsing, error }

class _AiReceiptScreenState extends ConsumerState<AiReceiptScreen> {
  _ReceiptPhase _phase = _ReceiptPhase.idle;
  String _error = '';
  String? _lastImagePath;

  @override
  void dispose() {
    ref.read(ocrServiceProvider).dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(settingsProvider).locale;
    String t(String key) => AppStrings.t(key, locale);
    final hasKey = ref.watch(settingsProvider).hasGeminiKey;

    return Scaffold(
      appBar: AppBar(title: Text(t('ai.receipt'))),
      body: SafeArea(
        child: hasKey
            ? _buildBody(context, locale, t)
            : AiKeyMissingView(locale: locale),
      ),
    );
  }

  Widget _buildBody(BuildContext context, String locale, String Function(String) t) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_phase) {
          _ReceiptPhase.ocr => _ImagePreview(
              path: _lastImagePath,
              label: t('ai.ocrProcessing'),
              scheme: scheme,
            ),
          _ReceiptPhase.parsing => AiParsingView(locale: locale),
          _ReceiptPhase.error => AiErrorView(
              locale: locale,
              message: _error,
              onRetry: () => setState(() => _phase = _ReceiptPhase.idle),
            ),
          _ReceiptPhase.idle => _buildChoice(context, locale, t),
        },
      ),
    );
  }

  Widget _buildChoice(BuildContext context, String locale, String Function(String) t) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00897B), Color(0xFF4DB6AC)],
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 44),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _ChoiceTile(
                icon: Icons.photo_camera_outlined,
                label: t('ai.camera'),
                onTap: () => _openCamera(context, locale),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _ChoiceTile(
                icon: Icons.photo_library_outlined,
                label: t('ai.gallery'),
                onTap: () => _openGallery(context, locale),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openCamera(BuildContext context, String locale) async {
    try {
      final path = await context.push<String>('/ai/receipt/camera');
      if (path != null && path.isNotEmpty) {
        await _processImage(path, locale);
      }
    } on AppException catch (error) {
      _fail(error.message);
    } on Exception {
      _fail(AppStrings.t('common.error', locale));
    }
  }

  Future<void> _openGallery(BuildContext context, String locale) async {
    try {
      final path = await ref.read(mediaServiceProvider).pickFromGallery();
      await _processImage(path, locale);
    } on AppException catch (error) {
      _fail(error.message);
    } on Exception {
      _fail(AppStrings.t('common.error', locale));
    }
  }

  Future<void> _processImage(String path, String locale) async {
    setState(() {
      _phase = _ReceiptPhase.ocr;
      _lastImagePath = path;
    });

    String text;
    try {
      text = await ref.read(ocrServiceProvider).recognizeText(path);
    } on AppException catch (error) {
      _fail(error.message);
      return;
    } on Exception {
      _fail(AppStrings.t('common.error', locale));
      return;
    }

    if (!mounted) return;
    setState(() => _phase = _ReceiptPhase.parsing);
    try {
      final gemini = ref.read(geminiServiceProvider);
      if (gemini == null) {
        _fail(AppStrings.t('ai.geminiKeyMissing', locale));
        return;
      }
      final parsed = await gemini.parseExpense(text);
      if (!mounted) return;
      await AiParseRunner.openConfirmation(
        context,
        ref,
        rawInput: text,
        source: AppStrings.t('ai.source.receipt', locale),
        parsed: parsed,
      );
      if (mounted) setState(() => _phase = _ReceiptPhase.idle);
    } on AppException catch (error) {
      _fail(error.message);
    } on Exception {
      _fail(AppStrings.t('common.error', locale));
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _ReceiptPhase.error;
      _error = message;
    });
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 34, color: scheme.primary),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    required this.path,
    required this.label,
    required this.scheme,
  });

  final String? path;
  final String label;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (path != null && path!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.file(
              File(path!),
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          )
        else
          const SizedBox(height: 220),
        const SizedBox(height: 24),
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        const SizedBox(height: 14),
        Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}
