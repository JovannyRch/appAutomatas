import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Which decorative treatment [AppBackground] renders behind a screen.
///
/// Replaces the four near-identical `FondoComponent`/`FondoComponent2/3/4`
/// classes the app used to carry (one hand-tuned rotation/size/position per
/// screen) with a single widget parametrized by variant.
enum AppBackgroundVariant { hero, wide, tall, flat }

/// The app's signature navy-gradient background with a rotated orange
/// accent panel. Meant to sit behind a screen's content inside a [Stack].
class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    this.variant = AppBackgroundVariant.hero,
  });

  final AppBackgroundVariant variant;

  @override
  Widget build(BuildContext context) {
    final gradient = Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: FractionalOffset(0.0, 0.6),
          end: FractionalOffset(0.0, 1.0),
          colors: [AppColors.navy, AppColors.navyDark],
        ),
      ),
    );

    if (variant == AppBackgroundVariant.flat) {
      return gradient;
    }

    final size = MediaQuery.sizeOf(context);
    final accent = _accentFor(variant, size);

    return Stack(children: [gradient, accent]);
  }

  Widget _accentFor(AppBackgroundVariant variant, Size screenSize) {
    const accentGradient = LinearGradient(
      colors: [AppColors.orangeDark, AppColors.orange],
    );

    switch (variant) {
      case AppBackgroundVariant.hero:
        return Positioned(
          top: -160.0,
          left: -20,
          child: Transform.rotate(
            angle: -pi / 5.0,
            child: Container(
              width: 500,
              height: 360,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60.0),
                gradient: accentGradient,
              ),
            ),
          ),
        );
      case AppBackgroundVariant.wide:
        return Positioned(
          top: -screenSize.height / 5,
          left: 0,
          child: Transform.rotate(
            angle: -pi,
            child: Container(
              width: screenSize.width * 1.30,
              height: screenSize.height / 3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(220.0),
                gradient: accentGradient,
              ),
            ),
          ),
        );
      case AppBackgroundVariant.tall:
        return Positioned(
          top: -285.0,
          left: -60,
          child: Transform.rotate(
            angle: -pi / 2.45,
            child: Container(
              width: 600,
              height: 380,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60.0),
                gradient: accentGradient,
              ),
            ),
          ),
        );
      case AppBackgroundVariant.flat:
        return const SizedBox.shrink();
    }
  }
}
