import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/automaton_view_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/automaton_summary.dart';
import '../../widgets/automaton/diagram_card.dart';
import '../../widgets/automaton/diagram_export.dart';
import '../../widgets/automaton/transition_table.dart';
import '../../widgets/dialogs/validate_string_sheet.dart';
import '../../widgets/layout/section_title.dart';
import 'conversion_steps_screen.dart';
import 'string_simulation_screen.dart';

/// Results for both flows (regex and hand-built automaton): the minimal
/// DFA's diagram, the step-by-step entry point, key facts and the table.
/// "Evaluar cadena" stays pinned at the bottom.
class AutomatonResultsScreen extends StatelessWidget {
  const AutomatonResultsScreen({super.key, required this.viewModel});

  final AutomatonViewModel viewModel;

  String get _titulo => viewModel.sourceExpression == null
      ? 'AFD mínimo'
      : 'ER: ${viewModel.sourceExpression}';

  void _evaluar(BuildContext context) {
    final automata = viewModel.automata;
    showValidateStringSheet(
      context,
      validate: viewModel.validarCadena,
      subjectLabel:
          viewModel.sourceExpression != null ? 'lenguaje' : 'autómata',
      onSimulate: (cadena) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              StringSimulationScreen(automata: automata, cadena: cadena),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final automata = viewModel.automata;
    final theme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resultado'),
        actions: [
          _ShareMenu(automata: automata, titulo: _titulo),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: _BottomAction(
        child: FilledButton.icon(
          onPressed: () => _evaluar(context),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Evaluar Cadena'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (viewModel.sourceExpression != null) ...[
            Text('Expresión regular', style: theme.bodyMedium),
            const SizedBox(height: 2),
            SelectableText(
              viewModel.sourceExpression!,
              style: theme.headlineSmall?.copyWith(letterSpacing: 0.5),
            ),
            const SizedBox(height: 20),
          ],
          const SectionTitle('AFD mínimo',
              subtitle: 'Sin estado de error. Toca el diagrama para ampliarlo.'),
          DiagramCard(automata: automata, title: _titulo),
          if (viewModel.steps.isNotEmpty) ...[
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ConversionStepsScreen(steps: viewModel.steps),
                ),
              ),
              icon: const Icon(Icons.timeline_rounded),
              label: const Text('Ver paso a paso'),
            ),
          ],
          const SizedBox(height: 28),
          const SectionTitle('Resumen'),
          AutomatonSummary(automata: automata),
          const SizedBox(height: 28),
          const SectionTitle('Tabla de transiciones',
              subtitle: '→ estado inicial · * estado final'),
          TransitionTable(automata: automata),
        ],
      ),
    );
  }
}

/// White bar with a hairline on top that holds the screen's main action.
class _BottomAction extends StatelessWidget {
  const _BottomAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: child,
        ),
      ),
    );
  }
}

/// "Compartir" menu: diagram image (system share sheet) or the transition
/// table copied as text.
class _ShareMenu extends StatelessWidget {
  const _ShareMenu({required this.automata, required this.titulo});

  final Automata automata;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ShareAction>(
      tooltip: 'Compartir',
      icon: const Icon(Icons.ios_share_rounded),
      onSelected: (action) {
        switch (action) {
          case _ShareAction.imagen:
            shareDiagram(context, automata, titulo: titulo);
          case _ShareAction.tabla:
            copyTransitionTable(context, automata, titulo: titulo);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _ShareAction.imagen,
          child: ListTile(
            leading: Icon(Icons.image_outlined),
            title: Text('Compartir diagrama'),
          ),
        ),
        PopupMenuItem(
          value: _ShareAction.tabla,
          child: ListTile(
            leading: Icon(Icons.content_copy_outlined),
            title: Text('Copiar tabla de transiciones'),
          ),
        ),
      ],
    );
  }
}

enum _ShareAction { imagen, tabla }
