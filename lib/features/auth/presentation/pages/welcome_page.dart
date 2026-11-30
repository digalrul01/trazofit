import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = context.tr;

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
            // ── 1. Imagen de fondo a pantalla completa con fallback ────────
            Image.asset(
              'assets/images/welcome_bg.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.0, -0.25),
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF0B0F19),
                        Color(0xFF000000),
                      ],
                    ),
                  ),
                );
              },
            ),

            // ── 2. Overlay de contraste vertical ───────────────────────────
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.95),
                  ],
                  stops: const [0.0, 0.45, 0.85],
                ),
              ),
            ),

            // ── 3. Contenido (Header arriba y Acciones abajo) ───────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.xxl),

                    // Cabecera: Wordmark tipográfico centrado ("TRAZO" en blanco + "FIT" en primary)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'TRAZO',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4.5,
                            ),
                          ),
                          TextSpan(
                            text: 'FIT',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppColors.primary,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4.5,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      tr.welcomeTagline,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),

                    const Spacer(),

                    // Bloque de acciones inferior
                    // Botón principal blanco estilo píldora/redondeado
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context.push(
                            AppRoutes.auth,
                            extra: {'register': true},
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        icon: const Icon(
                          Icons.mail_outline_rounded,
                          size: 20,
                          color: Colors.black,
                        ),
                        label: Text(tr.signUpWithEmail),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Botón secundario estilo cristal/oscuro con borde sutil
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () {
                          ref
                              .read(trazofitControllerProvider.notifier)
                              .continueInOfflineMode();
                          final state = ref.read(trazofitControllerProvider);
                          if (!state.onboardingCompleted) {
                            context.go(AppRoutes.onboarding);
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF131926).withValues(alpha: 0.85),
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                            color: Color(0xFF1F2937),
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          tr.alreadyHaveAccount,
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF94A3B8),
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
                          child: Text(
                            tr.logInAction,
                            style: GoogleFonts.plusJakartaSans(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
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
