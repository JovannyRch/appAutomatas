import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../screens/results/automaton_diagram_screen.dart';
import '../../theme/app_colors.dart';
import 'automaton_diagram.dart';

/// Fitted, static diagram in a soft card; tapping it opens the zoomable
/// full-screen view. Static on purpose: inside a scrolling page, pan/zoom
/// gestures would steal vertical scrolling.
class DiagramCard extends StatelessWidget {
  const DiagramCard({
    super.key,
    required this.automata,
    this.title = 'Diagrama',
    this.height = 240,
  });

  final Automata automata;

  /// Title of the full-screen view (and of the shared image).
  final String title;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AutomatonDiagramScreen(automata: automata, title: title),
          ),
        ),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AutomatonDiagram(automata: automata),
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: 12,
                bottom: 10,
                child: Row(
                  children: [
                    Icon(Icons.open_in_full_rounded,
                        color: AppColors.muted, size: 15),
                    SizedBox(width: 6),
                    Text('Toca para ampliar',
                        style:
                            TextStyle(color: AppColors.muted, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
