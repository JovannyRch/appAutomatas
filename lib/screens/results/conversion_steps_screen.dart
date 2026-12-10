import 'package:flutter/material.dart';

import '../../models/conversion_step.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/diagram_card.dart';
import '../../widgets/automaton/transition_table.dart';
import '../../widgets/layout/section_title.dart';
import '../../widgets/layout/surface_card.dart';

/// One tab per pipeline stage (AFN-ε → AFN → AFD → AFD mínimo → Final),
/// each with an explanation, its diagram, legend and transition table.
class ConversionStepsScreen extends StatelessWidget {
  const ConversionStepsScreen({super.key, required this.steps});

  final List<ConversionStep> steps;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: steps.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Paso a paso'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.ink,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.ink,
            dividerColor: AppColors.hairline,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600),
            tabs: [
              for (var i = 0; i < steps.length; i++)
                Tab(text: '${i + 1}. ${steps[i].title}'),
            ],
          ),
        ),
        bottomNavigationBar: _StepNavigationBar(total: steps.length),
        body: TabBarView(
          children: [for (final step in steps) _StepView(step: step)],
        ),
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  const _StepView({required this.step});

  final ConversionStep step;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        SurfaceCard(
          child: Text(step.description,
              style: Theme.of(context).textTheme.bodyLarge),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Diagrama'),
        DiagramCard(automata: step.automata, title: step.title),
        if (step.legend.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionTitle('Cada estado representa',
              subtitle: 'El conjunto de estados del AFN que agrupa.'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in step.legend.entries)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${entry.key} = ${entry.value}',
                    style: const TextStyle(
                      color: AppColors.accentDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        const SectionTitle('Tabla de transiciones'),
        TransitionTable(automata: step.automata),
      ],
    );
  }
}

/// Fixed "Anterior · Paso i de n · Siguiente" bar, kept in sync with the
/// tabs (whether the user taps, swipes or uses the buttons).
class _StepNavigationBar extends StatelessWidget {
  const _StepNavigationBar({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final index = controller.index;
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: index > 0
                        ? () => controller.animateTo(index - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Anterior'),
                  ),
                  Expanded(
                    child: Text(
                      'Paso ${index + 1} de $total',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: index < total - 1
                        ? () => controller.animateTo(index + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                    label: const Text('Siguiente'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
