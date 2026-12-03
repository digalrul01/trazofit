import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _tryNavigate();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _tryNavigate() {
    if (!mounted || _navigated) return;
    final state = ref.read(trazofitControllerProvider);
    if (!state.bootstrapped) {
      // Reintentar cuando termine de bootear
      return;
    }

    _navigated = true;

    if (state.authMode == AuthMode.signedIn) {
      if (!state.onboardingCompleted) {
        context.go(AppRoutes.onboarding);
      } else {
        context.go(AppRoutes.home);
      }
    } else {
      context.go(AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppState>(trazofitControllerProvider, (prev, next) {
      if (_controller.isCompleted && next.bootstrapped && !_navigated) {
        _tryNavigate();
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    const lightSplashBg = AppColors.lightBackground;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: isDark ? Colors.black : lightSplashBg,
      ),
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : lightSplashBg,
        body: isDark
            ? Center(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PepeMark(size: 92),
                            SizedBox(width: 14),
                            TrazoMark(size: 44),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'TRAZOFIT',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : FadeTransition(
                opacity: _fadeAnimation,
                child: SizedBox.expand(
                  child: Image.asset(
                    'assets/images/pepe_splash_light.jpg',
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PepeMark(size: 92),
                                SizedBox(width: 14),
                                TrazoMark(size: 44),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'TRAZOFIT',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4.5,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
