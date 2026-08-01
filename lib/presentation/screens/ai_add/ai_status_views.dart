import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';

import '../../widgets/empty_state.dart';
import '../../widgets/skeleton_loader.dart';

/// An animated "Parsing with AI" state with skeleton lines.
class AiParsingView extends StatelessWidget {
  const AiParsingView({super.key, required this.locale});

  final String locale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _PulsingIcon(locale: locale),
          const SizedBox(height: 24),
          Text(
            AppStrings.t('ai.parsing', locale),
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t('ai.parsingHint', locale),
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          const SkeletonLoader(width: 260, height: 14),
          const SizedBox(height: 10),
          const SkeletonLoader(width: 200, height: 14),
          const SizedBox(height: 10),
          const SkeletonLoader(width: 240, height: 14),
          const SizedBox(height: 10),
          const SkeletonLoader(width: 180, height: 14),
        ],
      ),
    );
  }
}

class _PulsingIcon extends StatefulWidget {
  const _PulsingIcon({required this.locale});

  final String locale;

  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4F6BED), Color(0xFF7C4DFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.35),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 38),
      ),
    );
  }
}

/// State shown when the user has not configured a Gemini API key yet.
class AiKeyMissingView extends ConsumerWidget {
  const AiKeyMissingView({super.key, required this.locale});

  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyState(
      icon: Icons.key_outlined,
      title: AppStrings.t('ai.geminiKeyMissing', locale),
      subtitle: AppStrings.t('ai.geminiKeyHint', locale),
      action: FilledButton.icon(
        onPressed: () => context.go('/settings'),
        icon: const Icon(Icons.settings_outlined),
        label: Text(AppStrings.t('ai.goToSettings', locale)),
      ),
    );
  }
}

/// State shown when parsing fails; offers a retry action.
class AiErrorView extends StatelessWidget {
  const AiErrorView({
    super.key,
    required this.locale,
    required this.message,
    required this.onRetry,
  });

  final String locale;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: AppStrings.t('common.error', locale),
      subtitle: message,
      action: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: Text(AppStrings.t('ai.retry', locale)),
      ),
    );
  }
}
