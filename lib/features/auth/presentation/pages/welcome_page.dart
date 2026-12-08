import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = context.tr;
    final state = ref.watch(trazofitControllerProvider);
    final weightUnit = state.weightUnit;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.black,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── 1. Imagen de bienvenida con Pepe en el gimnasio ──
            Image.asset(
              'assets/images/welcome_bg.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: AppColors.darkBackground),
            ),

            // ── 2. Overlay de contraste vertical (zona inferior para botones) ──
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.22),
                    Colors.black.withValues(alpha: 0.34),
                    Colors.black.withValues(alpha: 0.96),
                  ],
                  stops: const [0.0, 0.52, 0.85],
                ),
              ),
            ),

            // ── 3. Contenido (Selector rápido de unidades + Bloque de acciones inferior) ──
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.topRight,
                      child: _WelcomeUnitPillSelector(
                        selected: weightUnit,
                        onSelected: (unit) => ref
                            .read(trazofitControllerProvider.notifier)
                            .setWeightUnit(unit),
                      ),
                    ),
                    const Spacer(),
                    const TrazoFitWordmark(fontSize: 30, color: Colors.white),
                    const SizedBox(height: AppSpacing.xl),

                    // Botón principal blanco estilo píldora
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context.push(
                            AppRoutes.auth,
                            extra: {'register': true},
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.ink,
                          elevation: 0,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        icon: const Icon(
                          Icons.mail_outline_rounded,
                          size: 20,
                          color: AppColors.ink,
                        ),
                        label: Text(tr.signUpWithEmail),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Botón secundario oscuro translúcido con borde fino 1px
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () {
                          ref
                              .read(trazofitControllerProvider.notifier)
                              .continueInOfflineMode();
                          final nextState = ref.read(
                            trazofitControllerProvider,
                          );
                          if (!nextState.onboardingCompleted) {
                            context.go(AppRoutes.onboarding);
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.darkSurface.withValues(
                            alpha: 0.86,
                          ),
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                            color: AppColors.darkBorder,
                            width: 1.0,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(tr.continueOffline),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Fila inferior: ¿Ya tienes cuenta? Iniciar sesión
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          tr.alreadyHaveAccount,
                          style: GoogleFonts.inter(
                            color: AppColors.darkTextSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            context.push(
                              AppRoutes.auth,
                              extra: {'register': false},
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            child: Text(
                              tr.logInAction,
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                decoration: TextDecoration.underline,
                                decorationColor: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeUnitPillSelector extends StatelessWidget {
  const _WelcomeUnitPillSelector({
    required this.selected,
    required this.onSelected,
  });

  final WeightUnit selected;
  final ValueChanged<WeightUnit> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('welcome_units_selector'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.darkSurface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.darkBorder, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: WeightUnit.values.map((unit) {
          final isSelected = unit == selected;
          return GestureDetector(
            onTap: () => onSelected(unit),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppDecorations.accentInk(context)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              alignment: Alignment.center,
              child: Text(
                unit.symbol,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? AppColors.ink
                      : AppColors.darkTextSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
