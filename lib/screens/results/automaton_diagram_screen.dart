import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../widgets/automaton/automaton_diagram.dart';
import '../../widgets/automaton/diagram_export.dart';
import '../../widgets/background/app_background.dart';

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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Compartir diagrama',
              icon: const Icon(Icons.share),
              onPressed: () => shareDiagram(context, widget.automata,
                  titulo: widget.title),
            ),
          ),
          IconButton(
            tooltip: 'Restablecer zoom',
            icon: const Icon(Icons.center_focus_strong),
            onPressed: () => _controller.value = Matrix4.identity(),
          ),
        ],
      ),
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.flat),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: ZoomableAutomatonDiagram(
                automata: widget.automata,
                transformationController: _controller,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
