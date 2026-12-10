import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../screens/results/automaton_diagram_screen.dart';
import 'automaton_diagram.dart';

/// Static, fitted diagram in a translucent card; tapping it opens the
/// zoomable full-screen view.
class DiagramCard extends StatelessWidget {
  const DiagramCard({super.key, required this.automata, this.title = 'Diagrama'});

  final Automata automata;

  /// Title of the full-screen view.
  final String title;

  void _openFullScreen(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AutomatonDiagramScreen(automata: automata, title: title),
        ),
      );

  // Static here (no pan/zoom) so vertical drags still scroll the page;
  // tapping opens the zoomable full-screen view.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
      child: Card(
        color: Colors.white.withValues(alpha: 0.08),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: () => _openFullScreen(context),
          child: SizedBox(
            height: 260,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AutomatonDiagram(automata: automata),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  right: 10,
                  bottom: 8,
                  child: Row(
                    children: [
                      Icon(Icons.zoom_out_map, color: Colors.white70, size: 16),
                      SizedBox(width: 4),
                      Text('Toca para ampliar',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
