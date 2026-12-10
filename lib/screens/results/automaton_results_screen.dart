import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/automaton_view_model.dart';
import '../../widgets/automaton/diagram_card.dart';
import '../../widgets/automaton/diagram_export.dart';
import '../../widgets/automaton/automaton_summary.dart';
import '../../widgets/automaton/transition_table.dart';
import '../../widgets/background/app_background.dart';
import '../../widgets/dialogs/validate_string_sheet.dart';
import '../../widgets/layout/info_card.dart';
import '../../widgets/layout/section_title.dart';
import 'conversion_steps_screen.dart';
import 'string_simulation_screen.dart';

/// The results screen for both the regex flow and the manual-automaton
/// builder flow — replaces the former `er_results.dart`/`ResultsER` and
/// `automata_results.dart`/`AutomataResults`, which were ~90% duplicated
/// code (this is also where the display bug in the old regex-flow screen,
/// which rendered a transition's input state instead of its output states,
/// lived; [TransitionTable] fixes that structurally by only existing once).
class AutomatonResultsScreen extends StatelessWidget {
  const AutomatonResultsScreen({super.key, required this.viewModel});

  final AutomatonViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final automata = viewModel.automata;
    final subjectLabel =
        viewModel.sourceExpression != null ? 'lenguaje' : 'autómata';

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showValidateStringSheet(
          context,
          validate: viewModel.validarCadena,
          subjectLabel: subjectLabel,
          onSimulate: (cadena) => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StringSimulationScreen(
                automata: automata,
                cadena: cadena,
              ),
            ),
          ),
        ),
        label: const Text('Evaluar Cadena'),
        icon: const Icon(Icons.spellcheck),
      ),
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.wide),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            'Autómata finito reducido',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 26.0,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        _ShareMenu(
                          automata: automata,
                          titulo: viewModel.sourceExpression == null
                              ? 'Autómata finito reducido'
                              : 'ER: ${viewModel.sourceExpression}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 70.0),
                    if (viewModel.sourceExpression != null) ...[
                      const SectionTitle('Expresión regular'),
                      InfoCard.text(
                        viewModel.sourceExpression!,
                        widthFraction: 0.75,
                      ),
                      const SizedBox(height: 10.0),
                    ],
                    const SectionTitle('Diagrama'),
                    DiagramCard(automata: automata),
                    if (viewModel.steps.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6.0),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ConversionStepsScreen(
                                steps: viewModel.steps,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.timeline),
                          label: const Text('Ver paso a paso'),
                        ),
                      ),
                    const SizedBox(height: 10.0),
                    AutomatonSummary(automata: automata),
                    const SizedBox(height: 20.0),
                    const SectionTitle('Tabla de transiciones'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Card(
                        color: Colors.transparent,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: TransitionTable(automata: automata),
                        ),
                      ),
                    ),
                    const SizedBox(height: 130.0),
                  ],
                ),
              ),
            ),
          ),
        ],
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
      icon: const Icon(Icons.share, color: Colors.white),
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
            leading: Icon(Icons.content_copy),
            title: Text('Copiar tabla de transiciones'),
          ),
        ),
      ],
    );
  }
}

enum _ShareAction { imagen, tabla }
