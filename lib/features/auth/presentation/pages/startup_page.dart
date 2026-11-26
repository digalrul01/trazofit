import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class StartupPage extends ConsumerWidget {
  const StartupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || !state.bootstrapped) {
        return;
      }
      if (state.authMode == AuthMode.signedOut ||
          state.authMode == AuthMode.pendingVerification) {
        context.go(AppRoutes.auth);
      } else if (!state.onboardingCompleted) {
        context.go(AppRoutes.onboarding);
      } else {
        context.go(AppRoutes.home);
      }
    });

    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PepeMark(size: 88),
              SizedBox(height: AppSpacing.lg),
              Text(
                'TrazoFit',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: AppSpacing.sm),
              Text('Pepe está preparando tu entreno.'),
            ],
          ),
        ),
      ),
    );
  }
}
