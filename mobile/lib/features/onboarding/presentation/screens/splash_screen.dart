import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/ambient_backdrop.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/glow.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: 2),
      () => context.go(AppPaths.onboarding),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AmbientBackdrop(
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Reveal(
                child: Glow(
                  size: 120,
                  glowSize: 140,
                  color: AppColors.primary.withValues(alpha: .15),
                  blur: 20,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: const Center(
                      child: AppIcon(
                        'audio_waveform',
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Reveal(
                index: 4,
                child: Text('JamCon', style: AppTypography.headlineLarge),
              ),
              const SizedBox(height: 8),
              Reveal(
                index: 6,
                child: Text(
                  'Find Your Perfect Jam',
                  style: AppTypography.geist(14, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
