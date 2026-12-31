import 'package:flutter/material.dart';

import 'package:millo_app/screens/login_screen.dart';
import 'package:millo_app/screens/onboarding_ai_brief_screen.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/ambient_background.dart';
import 'package:millo_app/widgets/glass_card.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.settings,
    required this.api,
    required this.onAuthenticated,
  });

  final AppSettings settings;
  final MilloApi api;
  final void Function(BuildContext context) onAuthenticated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/logos/millo.png',
                              height: 38,
                              width: 38,
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => _openShell(context),
                              child: Text(
                                'Skip',
                                style: theme.textTheme.labelMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 64),
                        const Center(child: HeroVisual()),
                        const SizedBox(height: 64),
                        Text(
                          'Your inbox, without the noise',
                          style: theme.textTheme.displayLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Important messages from real people rise to the top. '
                          'Receipts and newsletters stay quietly tucked away.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(height: 80),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openBrief(context),
                            icon: const Icon(PhRegular.arrowRight, size: 18),
                            label: const Text('Next'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openBrief(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnboardingAIBriefScreen(
          settings: settings,
          api: api,
          onAuthenticated: onAuthenticated,
        ),
      ),
    );
  }

  void _openShell(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          settings: settings,
          api: api,
          onAuthenticated: onAuthenticated,
        ),
      ),
    );
  }
}

class HeroVisual extends StatelessWidget {
  const HeroVisual({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return GlassCard(
      blur: 24,
      cornerRadius: 28,
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Inbox', style: theme.textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '4 unread',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ThreadRow(
              name: 'Sam Rivera',
              subject: 'Lease renewal: Suite 4B',
              preview: 'Hey Maya, can you sign the updated PDF before Friday?',
              time: '10:42',
              unread: true,
            ),
            const SizedBox(height: 10),
            _ThreadRow(
              name: 'Hannah Brooks',
              subject: 'Re: Team lunch next Tuesday',
              preview: 'Confirmed with the kitchen for 18 people.',
              time: '9:18',
              unread: false,
            ),
            const SizedBox(height: 10),
            _ThreadRow(
              name: 'Stripe',
              subject: 'Payout of \$4,280.00 on the way',
              preview: 'Your weekly transfer to Chase checking will arrive tomorrow.',
              time: 'Yesterday',
              unread: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.name,
    required this.subject,
    required this.preview,
    required this.time,
    required this.unread,
  });

  final String name;
  final String subject;
  final String preview;
  final String time;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = colors.onSurface.withValues(alpha: 0.72);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primary.withValues(alpha: 0.12),
            ),
            child: Center(
              child: Text(
                name.substring(0, 1).toUpperCase(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(name, style: theme.textTheme.labelMedium),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 11,
                        color: muted,
                        fontFamily: 'monospace',
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (unread) ...[
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
