import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/conversion_step.dart' show ordenNatural;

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
    // NFA stages carry ε-transitions (letter '') that aren't part of the
    // alphabet; give them their own column.
    final letras = [
      ...automata.alphabet.where((l) => l.isNotEmpty),
      if (automata.transitions.any((t) => t.leter.isEmpty)) '',
    ];
    final columns = <DataColumn>[
      const DataColumn(label: Text('Qs', style: _headerStyle)),
      for (final letra in letras)
        DataColumn(
          label: Text(letra.isEmpty ? 'ε' : letra,
              style: _headerStyle, textAlign: TextAlign.center),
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
            for (final letra in letras) DataCell(_cellFor(q, letra)),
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

  /// Union of every target of (q, letra): an NFA may list the same pair in
  /// several [Transicion]s (Thompson adds one per ε-edge).
  Widget _cellFor(String q, String letra) {
    final destinos = <String>{
      for (final t in automata.transitions)
        if (t.qinput == q && t.leter == letra) ...t.qouput,
    }.toList();
    final text = switch (destinos.length) {
      0 => '',
      1 => destinos.first,
      _ => '{${ordenNatural(destinos).join(', ')}}',
    };
    return Text(text, style: _cellStyle, textAlign: TextAlign.center);
  }
}
