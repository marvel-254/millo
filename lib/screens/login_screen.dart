import 'package:flutter/material.dart';

import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/ambient_background.dart';
import 'package:millo_app/widgets/glass_card.dart';

/// Sign-in screen.
///
/// Authentication is handled by the Millo API. Credentials are validated
/// server-side with password hashing; the app stores the returned session
/// token in secure storage. Google has been removed. Passkey is kept as a
/// visible entry point but is not wired yet.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.settings,
    required this.api,
    required this.onAuthenticated,
  });

  final AppSettings settings;
  final MilloApi api;
  final void Function(BuildContext context) onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _passwordVisible = false;
  bool _submitting = false;
  bool _signUp = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _passkey() async {
    _showMessage('Passkey sign-in is not wired yet.');
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      _showMessage('Enter your email and password.');
      return;
    }

    setState(() => _submitting = true);
    try {
      if (_signUp) {
        await widget.api.signUp(email: email, password: password);
      } else {
        await widget.api.signIn(email: email, password: password);
      }
      if (!mounted) return;
      widget.onAuthenticated(context);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is ApiException ? error.message : 'Sign in failed. Try again.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _createWorkspace() {
    setState(() => _signUp = !_signUp);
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
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Image.asset(
                                'assets/logos/millo.png',
                                height: 48,
                                width: 48,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _signUp ? 'Create account' : 'Welcome back',
                                      style: theme.textTheme.displayLarge,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _signUp
                                          ? 'Create an account to connect your mailbox.'
                                          : 'Sign in to pick up where you left off.',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: colors.onSurface.withValues(
                                              alpha: 0.72,
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          GlassCard(
                            blur: 20,
                            cornerRadius: 20,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _AuthButton(
                                        icon: PhRegular.fingerprint,
                                        label: 'Passkey',
                                        onTap: _passkey,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: colors.outlineVariant.withValues(
                                          alpha: 0.60,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'or sign in with email',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: colors.onSurface
                                                  .withValues(alpha: 0.72),
                                            ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: colors.outlineVariant.withValues(
                                          alpha: 0.60,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _AuthField(
                                  label: 'Email',
                                  icon: PhRegular.envelopeSimple,
                                  controller: _email,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  hint: 'you@company.com',
                                  fieldKey: const ValueKey<String>(
                                    'email_field',
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _AuthField(
                                  label: 'Password',
                                  icon: PhRegular.lockSimple,
                                  controller: _password,
                                  obscureText: !_passwordVisible,
                                  hint: 'Enter password',
                                  fieldKey: const ValueKey<String>(
                                    'password_field',
                                  ),
                                  suffix: IconButton(
                                    tooltip: _passwordVisible
                                        ? 'Hide password'
                                        : 'Show password',
                                    icon: Icon(
                                      _passwordVisible
                                          ? PhRegular.eyeSlash
                                          : PhRegular.eye,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    onPressed: () {
                                      setState(
                                        () => _passwordVisible =
                                            !_passwordVisible,
                                      );
                                    },
                                  ),
                                  labelAction: TextButton(
                                    onPressed: () {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Password reset is not wired in this build.',
                                              ),
                                            ),
                                          );
                                    },
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                FilledButton(
                                  onPressed: _submitting ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _submitting
                                      ? const SizedBox(
                                          height: 22,
                                          width: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(_signUp ? 'Create account' : 'Sign in'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _signUp
                                    ? 'Already have an account? Sign in'
                                    : 'New to Millo? Create account',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurface.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _createWorkspace,
                                style: TextButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  _signUp ? 'Sign in' : 'Create account',
                                  style: TextStyle(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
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

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: 0.90),
          foregroundColor: colors.onSurface,
          side: BorderSide(
            color: const Color(0xFFE1BFB5).withValues(alpha: 0.60),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: colors.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.label,
    required this.icon,
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.suffix,
    this.labelAction,
    this.fieldKey,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffix;
  final Widget? labelAction;
  final ValueKey<String>? fieldKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
            labelAction ?? const SizedBox.shrink(),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFE1BFB5).withValues(alpha: 0.60),
            ),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Icon(icon, size: 20, color: colors.onSurfaceVariant),
              ),
              Expanded(
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  obscureText: obscureText,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.80),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              suffix ?? const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}
