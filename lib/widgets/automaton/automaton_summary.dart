import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../layout/info_card.dart';
import '../layout/section_title.dart';

/// Alphabet / final states / initial state / state-count summary block.
/// Replaces the duplicated Row/Column of `contendor()` calls that used to
/// live in both `automata_results.dart` and `er_results.dart`.
class AutomatonSummary extends StatelessWidget {
  const AutomatonSummary({super.key, required this.automata});

  final Automata automata;

  @override
  Widget build(BuildContext context) {
    final finalStatesLabel = automata.finalStates.length == 1
        ? automata.finalStates.first
        : automata.finalStates.toString();

    return Column(
      children: [
        const SectionTitle('Alfabeto'),
        InfoCard.text(
          '${automata.alphabet}',
          widthFraction: 0.75,
        ),
        const SizedBox(height: 10.0),
        const SectionTitle('Estados finales'),
        InfoCard.text(
          finalStatesLabel,
          widthFraction: 0.75,
        ),
        const SizedBox(height: 10.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Column(
              children: [
                const SectionTitle('Estado inicial'),
                InfoCard.text(
                  automata.initialState,
                  widthFraction: 0.3,
                ),
              ],
            ),
            Column(
              children: [
                const SectionTitle('# de estados'),
                InfoCard.text(
                  '${automata.states.length}',
                  widthFraction: 0.3,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
