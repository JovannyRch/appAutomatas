import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/automaton_diagram.dart';
import '../../widgets/automaton/diagram_export.dart';

/// Full-screen, zoomable view of the automaton diagram.
class AutomatonDiagramScreen extends StatefulWidget {
  const AutomatonDiagramScreen({
    super.key,
    required this.automata,
    this.title = 'Diagrama',
  });

  final Automata automata;
  final String title;

  @override
  State<AutomatonDiagramScreen> createState() => _AutomatonDiagramScreenState();
}

class _AutomatonDiagramScreenState extends State<AutomatonDiagramScreen> {
  final _controller = TransformationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceSoft,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Restablecer zoom',
            icon: const Icon(Icons.center_focus_strong_outlined),
            onPressed: () => _controller.value = Matrix4.identity(),
          ),
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Compartir diagrama',
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => shareDiagram(context, widget.automata,
                  titulo: widget.title),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ZoomableAutomatonDiagram(
                  automata: widget.automata,
                  transformationController: _controller,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Pellizca para acercar · arrastra para mover',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
