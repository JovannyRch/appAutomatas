import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../theme/app_colors.dart';

/// Four key facts as compact tiles: states, alphabet, initial and final.
class AutomatonSummary extends StatelessWidget {
  const AutomatonSummary({super.key, required this.automata});

  final Automata automata;

  @override
  Widget build(BuildContext context) {
    final finales = automata.finalStates.isEmpty
        ? '—'
        : '{${automata.finalStates.join(', ')}}';
    final items = [
      ('Estados', '${automata.states.length}'),
      ('Alfabeto', '{${automata.alphabet.join(', ')}}'),
      ('Inicial', automata.initialState),
      ('Finales', finales),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value) in items)
              SizedBox(width: width, child: _Stat(label: label, value: value)),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
