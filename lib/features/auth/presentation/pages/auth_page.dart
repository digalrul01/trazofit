import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key, this.initialRegisterMode = false});

  final bool initialRegisterMode;

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late bool _registerMode;
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _registerMode = widget.initialRegisterMode;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = context.tr;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: tr.isEnglish ? 'Back' : 'Volver',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.welcome);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: TrazoFitWordmark(fontSize: 24)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _registerMode
                        ? (tr.isEnglish ? 'Create account' : 'Crear cuenta')
                        : (tr.isEnglish ? 'Welcome back' : 'Iniciar sesión'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _registerMode ? tr.signUpSubtitle : tr.signInSubtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    controller: _emailController,
                    label: tr.emailLabel,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: tr.passwordLabel,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                  if (state.noticeMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppDecorations.accentInk(
                          context,
                        ).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppDecorations.accentInk(
                            context,
                          ).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        state.noticeMessage!,
                        style: TextStyle(
                          color: AppDecorations.accentGreenInk(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  if (state.authMode == AuthMode.pendingVerification) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppDecorations.accentInk(
                          context,
                        ).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppDecorations.accentInk(
                            context,
                          ).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.mark_email_unread_outlined,
                                color: AppDecorations.accentInk(context),
                              ),
                              SizedBox(width: AppSpacing.sm),
                              Text(
                                'Verifica tu correo',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Hemos enviado un enlace a ${state.pendingVerificationEmail ?? _emailController.text.trim()}. Ábrelo para activar tu cuenta.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _loading ? null : _resendEmail,
                                  child: const Text('Reenviar enlace'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _loading
                                      ? null
                                      : _refreshVerification,
                                  child: const Text('Ya lo verifiqué'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppDecorations.onLime(context),
                              ),
                            )
                          : Text(
                              _registerMode
                                  ? (tr.isEnglish
                                        ? 'Create account'
                                        : 'Crear cuenta')
                                  : tr.logInAction,
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () {
                            setState(() {
                              _registerMode = !_registerMode;
                            });
                          },
                    child: Text(
                      _registerMode
                          ? (tr.isEnglish
                                ? 'Already have an account? Log in'
                                : '¿Ya tienes una cuenta? Inicia sesión')
                          : (tr.isEnglish
                                ? "Don't have an account? Sign up free"
                                : '¿No tienes cuenta? Regístrate gratis'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr.isEnglish
                ? 'Please enter a valid email address.'
                : 'Introduce un correo electrónico válido.',
          ),
        ),
      );
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr.isEnglish
                ? 'Password must be at least 6 characters.'
                : 'La contraseña debe tener al menos 6 caracteres.',
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    final controller = ref.read(trazofitControllerProvider.notifier);

    if (_registerMode) {
      await controller.registerWithEmail(email, password);
    } else {
      await controller.signInWithEmail(email, password);
    }

    if (mounted) {
      setState(() => _loading = false);
      _goNext();
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _loading = true);
    await ref
        .read(trazofitControllerProvider.notifier)
        .resendVerificationEmail();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _refreshVerification() async {
    setState(() => _loading = true);
    await ref.read(trazofitControllerProvider.notifier).refreshAuthStatus();
    if (mounted) {
      setState(() => _loading = false);
      _goNext();
    }
  }

  void _goNext() {
    final state = ref.read(trazofitControllerProvider);
    if (!mounted || !state.isAuthenticated) {
      return;
    }
    context.go(
      state.onboardingCompleted ? AppRoutes.home : AppRoutes.onboarding,
    );
  }
}
