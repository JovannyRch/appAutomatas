import 'package:flutter/material.dart';

import '../../models/conversion_step.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/diagram_card.dart';
import '../../widgets/automaton/transition_table.dart';
import '../../widgets/background/app_background.dart';
import '../../widgets/layout/section_title.dart';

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
          backgroundColor: AppColors.navy,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.orange,
            labelColor: AppColors.orange,
            unselectedLabelColor: Colors.white70,
            tabs: [
              for (var i = 0; i < steps.length; i++)
                Tab(text: '${i + 1}. ${steps[i].title}'),
            ],
          ),
        ),
        bottomNavigationBar: _StepNavigationBar(total: steps.length),
        body: Stack(
          children: [
            const AppBackground(variant: AppBackgroundVariant.flat),
            TabBarView(
              children: [
                for (var i = 0; i < steps.length; i++)
                  _StepView(step: steps[i]),
              ],
            ),
          ],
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
      padding: const EdgeInsets.only(top: 16, bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Card(
            color: Colors.white.withValues(alpha: 0.08),
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Text(
                step.description,
                style: const TextStyle(
                    color: Colors.white, fontSize: 15.5, height: 1.35),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Center(child: SectionTitle('Diagrama')),
        DiagramCard(automata: step.automata, title: step.title),
        if (step.legend.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Center(child: SectionTitle('Cada estado representa')),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final entry in step.legend.entries)
                  Chip(
                    backgroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.orange),
                    label: Text(
                      '${entry.key} = ${entry.value}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        const Center(child: SectionTitle('Tabla de transiciones')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Card(
            color: Colors.transparent,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: TransitionTable(automata: step.automata),
            ),
          ),
        ),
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
        return Material(
          color: AppColors.navy,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: index > 0
                        ? () => controller.animateTo(index - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Anterior'),
                  ),
                  Expanded(
                    child: Text(
                      'Paso ${index + 1} de $total',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: index < total - 1
                        ? () => controller.animateTo(index + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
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
