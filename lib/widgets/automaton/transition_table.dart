import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/conversion_step.dart' show ordenNatural;
import '../../theme/app_colors.dart';

/// Transition table in a hairline-bordered box. Adds an ε column and
/// merges NFA targets (`{q1, q2}`) when the automaton needs it. `→` marks
/// the initial state and `*` the final ones.
class TransitionTable extends StatelessWidget {
  const TransitionTable({super.key, required this.automata});

  final Automata automata;

  static const _cellStyle = TextStyle(
    color: AppColors.ink,
    fontSize: 16,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const _headerStyle = TextStyle(
    color: AppColors.muted,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    // NFA stages carry ε-transitions (letter '') that aren't part of the
    // alphabet; give them their own column.
    final letras = [
      ...automata.alphabet.where((l) => l.isNotEmpty),
      if (automata.transitions.any((t) => t.leter.isEmpty)) '',
    ];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hairline),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      // At least as wide as the card, so a narrow table fills it; wider
      // tables scroll sideways.
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor:
                  const WidgetStatePropertyAll(AppColors.surfaceSoft),
              headingRowHeight: 44,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 52,
              columnSpacing: 28,
              horizontalMargin: 16,
              dividerThickness: 1,
              columns: [
                const DataColumn(label: Text('Estado', style: _headerStyle)),
                for (final letra in letras)
                  DataColumn(
                    label:
                        Text(letra.isEmpty ? 'ε' : letra, style: _headerStyle),
                  ),
              ],
              rows: [
                for (final q in automata.states)
                  DataRow(
                    cells: [
                      DataCell(_StateLabel(
                        state: q,
                        initial: automata.initialState == q,
                        isFinal: automata.finalStates.contains(q),
                      )),
                      for (final letra in letras)
                        DataCell(Text(_destinos(q, letra), style: _cellStyle)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Union of every target of (q, letra): an NFA may list the same pair in
  /// several [Transicion]s (Thompson adds one per ε-edge).
  String _destinos(String q, String letra) {
    final destinos = <String>{
      for (final t in automata.transitions)
        if (t.qinput == q && t.leter == letra) ...t.qouput,
    }.toList();
    return switch (destinos.length) {
      0 => '—',
      1 => destinos.first,
      _ => '{${ordenNatural(destinos).join(', ')}}',
    };
  }
}

class _StateLabel extends StatelessWidget {
  const _StateLabel({
    required this.state,
    required this.initial,
    required this.isFinal,
  });

  final String state;
  final bool initial;
  final bool isFinal;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$state${initial ? ', inicial' : ''}${isFinal ? ', final' : ''}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            child: initial
                ? const Text('→',
                    style: TextStyle(color: AppColors.accent, fontSize: 16))
                : null,
          ),
          Text(
            state,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isFinal)
            const Text(' *',
                style: TextStyle(color: AppColors.accent, fontSize: 16)),
        ],
      ),
    );
  }
}
