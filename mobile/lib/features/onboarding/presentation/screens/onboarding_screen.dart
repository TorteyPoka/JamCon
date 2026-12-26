import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/responsive.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Photo(height: min(420, constraints.maxHeight * .56)),
                ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Reveal.column(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Discover Premium Jamming Studios',
                            style: AppTypography.sora(28, height: 1.2),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Book top-tier, soundproofed rehearsal rooms '
                            'equipped with professional gear in minutes.',
                            style: AppTypography.geist(
                              14,
                              height: 1.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 32),
                          const _Dots(),
                          const SizedBox(height: 32),
                          AppButton(
                            'Get Started',
                            onPressed: () => context.go(AppPaths.login),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/onboarding.jpg', fit: BoxFit.cover),
        const ColoredBox(color: Color(0x26111111)),
        Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: 100,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0),
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The pager dots. They slide in at the start of every two-second cycle, as
/// in the prototype.
class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  late final _offset = Tween(begin: -200.0, end: 0.0).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .25, curve: Curves.easeOut),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _offset,
    builder: (context, child) =>
        Transform.translate(offset: Offset(_offset.value, 0), child: child),
    child: Row(
      spacing: 8,
      children: [
        for (final (width, color) in [
          (24.0, AppColors.primary),
          (6.0, AppColors.border),
          (6.0, AppColors.border),
        ])
          Container(
            width: width,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    ),
  );
}
