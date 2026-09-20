import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';

/// The transition-table `DataTable`. Built once here, correctly, replacing
/// the two near-identical `_crearTabla()` copies that used to live in
/// `automata_results.dart` and `er_results.dart` — one of which rendered
/// `t.qinput` instead of `t.qouput` and mangled the closing bracket on
/// multi-state transitions.
class TransitionTable extends StatelessWidget {
  const TransitionTable({super.key, required this.automata});

  final Automata automata;

  static const _cellStyle = TextStyle(color: Colors.white, fontSize: 20.0);
  static const _headerStyle = TextStyle(color: Colors.white, fontSize: 17.0);

  @override
  Widget build(BuildContext context) {
    final columns = <DataColumn>[
      const DataColumn(label: Text('Qs', style: _headerStyle)),
      for (final letra in automata.alphabet)
        DataColumn(
          label: Text(letra, style: _headerStyle, textAlign: TextAlign.center),
        ),
    ];

    final rows = <DataRow>[
      for (final q in automata.states)
        DataRow(
          cells: [
            DataCell(Text(
              _stateLabel(q),
              style: _cellStyle,
              textAlign: TextAlign.center,
            )),
            for (final letra in automata.alphabet)
              DataCell(_cellFor(automata.getTrasiciones(q, letra))),
          ],
        ),
    ];

    return DataTable(columns: columns, rows: rows);
  }

  String _stateLabel(String q) {
    var label = q;
    if (automata.finalStates.contains(q)) label = '*$label';
    if (automata.initialState == q) label = '-> $label';
    return label;
  }

  Widget _cellFor(Transicion? t) {
    if (t == null) return const Text('');
    final text = t.qouput.length == 1
        ? t.qouput.first
        : t.qouput.toString().replaceAll('[', '{').replaceAll(']', '}');
    return Text(text, style: _cellStyle, textAlign: TextAlign.center);
  }
}
