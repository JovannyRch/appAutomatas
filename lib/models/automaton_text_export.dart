import '../calculadora/conversion_automatas.dart';

/// Plain-text transition table, aligned with spaces so it reads well in
/// a chat, a note or a homework document. `→` marks the initial state and
/// `*` the final ones; NFA cells list target sets as `{q1, q2}`.
String transitionTableText(Automata a, {String? titulo}) {
  final letras = [
    ...a.alphabet.where((l) => l.isNotEmpty),
    if (a.transitions.any((t) => t.leter.isEmpty)) '',
  ];

  String celda(String q, String letra) {
    final destinos = <String>{
      for (final t in a.transitions)
        if (t.qinput == q && t.leter == letra) ...t.qouput,
    }.toList();
    if (destinos.isEmpty) return '—';
    if (destinos.length == 1) return destinos.first;
    return '{${destinos.join(', ')}}';
  }

  String etiqueta(String q) =>
      '${q == a.initialState ? '→' : ' '}${a.finalStates.contains(q) ? '*' : ' '}$q';

  final filas = <List<String>>[
    ['', for (final l in letras) l.isEmpty ? 'ε' : l],
    for (final q in a.states) [etiqueta(q), for (final l in letras) celda(q, l)],
  ];
  final anchos = [
    for (var c = 0; c < filas.first.length; c++)
      filas.map((f) => f[c].length).reduce((x, y) => x > y ? x : y),
  ];
  String linea(List<String> f) => [
        for (var c = 0; c < f.length; c++) f[c].padRight(anchos[c]),
      ].join(' | ').trimRight();

  final lineas = <String>[
    if (titulo != null) ...[titulo, ''],
    linea(filas.first),
    [for (final w in anchos) '-' * w].join('-+-'),
    for (final f in filas.skip(1)) linea(f),
    '',
    '→ estado inicial   * estado final',
  ];
  return lineas.join('\n');
}
