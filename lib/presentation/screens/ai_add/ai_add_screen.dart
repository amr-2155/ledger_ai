import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../providers/settings_provider.dart';

/// The AI add hub: choose how to enter the expense.
class AiAddScreen extends StatelessWidget {
  const AiAddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('ai.title', 'en'))),
      body: SafeArea(
        child: Consumer(
          builder: (context, ref, _) {
            final locale = ref.watch(settingsProvider).locale;
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t('ai.subtitle', locale),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  _AiModeCard(
                    icon: Icons.text_fields_rounded,
                    colors: const [Color(0xFF4F6BED), Color(0xFF5E9BFF)],
                    title: AppStrings.t('ai.text', locale),
                    subtitle: AppStrings.t('ai.textHint', locale),
                    onTap: () => context.push('/ai/text'),
                  ),
                  const SizedBox(height: 14),
                  _AiModeCard(
                    icon: Icons.mic_rounded,
                    colors: const [Color(0xFF7C4DFF), Color(0xFFB388FF)],
                    title: AppStrings.t('ai.voice', locale),
                    subtitle: AppStrings.t('ai.voiceHint', locale),
                    onTap: () => context.push('/ai/voice'),
                  ),
                  const SizedBox(height: 14),
                  _AiModeCard(
                    icon: Icons.receipt_long_rounded,
                    colors: const [Color(0xFF00897B), Color(0xFF4DB6AC)],
                    title: AppStrings.t('ai.receipt', locale),
                    subtitle: AppStrings.t('ai.receiptHint', locale),
                    onTap: () => context.push('/ai/receipt'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AiModeCard extends StatelessWidget {
  const _AiModeCard({
    required this.icon,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> colors;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .outlineVariant
                  .withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: colors),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
