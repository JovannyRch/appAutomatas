import 'package:flutter/material.dart';

/// A translucent card sized as a fraction of the screen, used to present a
/// labeled piece of automaton info (alphabet, initial state, etc). Replaces
/// the `contenedor()`/`contendor()` helpers (same widget, two misspelled
/// names) plus `textoInfo()`, both duplicated across several screens.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.widthFraction,
    this.heightFraction,
  });

  factory InfoCard.text(
    String text, {
    Key? key,
    double? widthFraction,
    double? heightFraction,
  }) {
    return InfoCard(
      key: key,
      widthFraction: widthFraction,
      heightFraction: heightFraction,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 20.0),
      ),
    );
  }

  final Widget child;
  final double? widthFraction;
  final double? heightFraction;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return SizedBox(
      width: widthFraction == null ? null : size.width * widthFraction!,
      height: heightFraction == null ? null : size.height * heightFraction!,
      child: Card(
        color: Colors.white.withValues(alpha: 0.08),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: child,
        ),
      ),
    );
  }
}
