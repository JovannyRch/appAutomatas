import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// A small bold orange label used above an [InfoCard] or form section.
/// Replaces the `titulo()` helper copy-pasted across several screens.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.orange,
        fontSize: 15.0,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
