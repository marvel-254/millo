import 'package:flutter/material.dart';

import 'package:millo_app/screens/login_screen.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/widgets/ambient_background.dart';
import 'package:millo_app/widgets/glass_card.dart';

/// Onboarding step 2: what Millo does, with the 3D brief visual.
///
/// Source: `stitch_threadmymail_ai_client/onboarding_3d_ai_brief/`.
class OnboardingAIBriefScreen extends StatefulWidget {
  const OnboardingAIBriefScreen({
    super.key,
    required this.settings,
    required this.api,
    required this.onAuthenticated,
  });

  final AppSettings settings;
  final MilloApi api;
  final void Function(BuildContext context) onAuthenticated;

  @override
  State<OnboardingAIBriefScreen> createState() =>
      _OnboardingAIBriefScreenState();
}

class _OnboardingAIBriefScreenState extends State<OnboardingAIBriefScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..value = 0.5;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced == _reduceMotion) return;
    _reduceMotion = reduced;
    if (reduced) {
      _float
        ..stop()
        ..value = 0.5;
    } else {
      _float
        ..stop()
        ..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          settings: widget.settings,
          api: widget.api,
          onAuthenticated: widget.onAuthenticated,
        ),
      ),
    );
  }

  void _openShell() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          settings: widget.settings,
          api: widget.api,
          onAuthenticated: widget.onAuthenticated,
        ),
      ),
    );
  }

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
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Header(onSkip: _openShell),
                          const SizedBox(height: 40),
                          Center(
                            child: AnimatedBuilder(
                              animation: _float,
                              builder: (context, child) {
                                final t = _float.value;
                                return Transform.translate(
                                  offset: Offset(0, (0.5 - t) * 16),
                                  child: Transform.rotate(
                                    angle: (t - 0.5) * 0.04,
                                    child: child,
                                  ),
                                );
                              },
                              child: GlassCard(
                                blur: 24,
                                cornerRadius: 20,
                                padding: const EdgeInsets.all(12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.asset(
                                    'assets/images/ai_brief_3d.png',
                                    fit: BoxFit.cover,
                                    width: 300,
                                    height: 300,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),
                          Text(
                            'Meet Millo, right in your inbox',
                            style: theme.textTheme.displayLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Ask a quick question, pull up an old receipt, or '
                            'draft a reply without digging through folders.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.72),
                            ),
                          ),
                          const SizedBox(height: 40),
                          _Footer(
                            onBack: () => Navigator.of(context).pop(),
                            onContinue: _openLogin,
                          ),
                        ],
                      ),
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
}

class _Header extends StatelessWidget {
  const _Header({required this.onSkip});

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Image.asset(
          'assets/logos/millo.png',
          height: 36,
          width: 36,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        Text(
          'Millo',
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: 'Plus Jakarta Sans',
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: onSkip,
          style: TextButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.70),
            foregroundColor: colors.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: BorderSide(
                color: const Color(0xFFE1BFB5).withValues(alpha: 0.60),
              ),
            ),
          ),
          child: const Text('Skip'),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.onBack, required this.onContinue});

  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: onBack,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.80),
                    foregroundColor: colors.onSurface,
                    side: BorderSide(
                      color: const Color(0xFFE1BFB5).withValues(alpha: 0.60),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: onContinue,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Get started'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
