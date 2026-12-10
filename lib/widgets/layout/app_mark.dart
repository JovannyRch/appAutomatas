import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Brand mark shown next to the app name: white glyph on an ink square,
/// like BoolLab's.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: Icon(Icons.hub_outlined, color: Colors.white, size: size * 0.55),
    );
  }
}
