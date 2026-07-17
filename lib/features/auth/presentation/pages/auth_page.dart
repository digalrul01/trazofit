import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _emailController = TextEditingController(text: 'atleta@trazofit.app');
  final _passwordController = TextEditingController(text: '123456');
  bool _registerMode = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SizedBox(height: AppSpacing.xl),
            const PepeMark(size: 74),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _registerMode ? 'Crea tu cuenta' : 'Entra a entrenar',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Seguimiento serio, rapido y sin ruido. Pepe te acompana cuando toca apretar.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _passwordController,
              label: 'Password',
              obscureText: true,
            ),
            if (state.noticeMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Text(
                  state.noticeMessage!,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                state.errorMessage!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (state.authMode == AuthMode.pendingVerification) ...[
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verifica tu correo',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Hemos enviado el enlace a ${state.pendingVerificationEmail ?? _emailController.text.trim()}. Cuando lo abras, vuelve aquí e inicia sesión.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _loading
                                ? null
                                : () => _oauth(
                                      () => ref
                                          .read(trazofitControllerProvider.notifier)
                                          .resendVerificationEmail(),
                                    ),
                            child: const Text('Reenviar email'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: _loading
                                ? null
                                : () => _oauth(
                                      () => ref
                                          .read(trazofitControllerProvider.notifier)
                                          .refreshAuthStatus(),
                                    ),
                            child: const Text('Ya lo he verificado'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: Text(_registerMode ? 'Registrarme' : 'Entrar'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: _loading
                  ? null
                  : () => setState(() => _registerMode = !_registerMode),
              child: Text(
                _registerMode
                    ? 'Ya tengo cuenta'
                    : 'Crear cuenta nueva',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _oauth(
                              () => ref
                                  .read(trazofitControllerProvider.notifier)
                                  .signInWithGoogle(),
                            ),
                    icon: const Icon(Icons.g_mobiledata),
                    label: const Text('Google'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _oauth(
                              () => ref
                                  .read(trazofitControllerProvider.notifier)
                                  .signInWithApple(),
                            ),
                    icon: const Icon(Icons.apple),
                    label: const Text('Apple'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    final controller = ref.read(trazofitControllerProvider.notifier);
    if (_registerMode) {
      await controller.registerWithEmail(
        _emailController.text,
        _passwordController.text,
      );
    } else {
      await controller.signInWithEmail(
        _emailController.text,
        _passwordController.text,
      );
    }
    setState(() => _loading = false);
    _goNext();
  }

  Future<void> _oauth(Future<void> Function() action) async {
    setState(() => _loading = true);
    await action();
    setState(() => _loading = false);
    _goNext();
  }

  void _goNext() {
    final state = ref.read(trazofitControllerProvider);
    if (!mounted || !state.isAuthenticated) {
      return;
    }
    context.go(state.onboardingCompleted ? AppRoutes.home : AppRoutes.onboarding);
  }
}
