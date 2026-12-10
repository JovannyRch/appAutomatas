import '../calculadora/conversion_automatas.dart';

/// One stage of the conversion pipeline, ready to display: a short title,
/// an explanation for students, the automaton at that stage and, for the
/// subset construction, what each state stands for.
class ConversionStep {
  const ConversionStep({
    required this.title,
    required this.description,
    required this.automata,
    this.legend = const {},
  });

  final String title;
  final String description;
  final Automata automata;

  /// State name → meaning, e.g. `A` → `{1, 3, 5}`.
  final Map<String, String> legend;
}

/// Builds the step list from the automata the pipeline produced. Any of
/// [thompson]/[input]/[nfa] may be absent depending on the flow.
List<ConversionStep> buildConversionSteps({
  Automata? thompson,
  Automata? input,
  Automata? nfa,
  required Automata dfa,
  required Automata dfaMin,
  required Automata result,
}) {
  final steps = <ConversionStep>[];

  if (thompson != null) {
    steps.add(ConversionStep(
      title: 'AFN-ε',
      description:
          'Construcción de Thompson: cada símbolo se vuelve un autómata de '
          'dos estados y los operadores (+ unión, . concatenación, * '
          'cerradura de Kleene) los combinan con transiciones ε. Resultado: '
          '${_estados(thompson.states.length)}.',
      automata: thompson,
    ));
  }
  if (input != null) {
    final conEpsilon = input.transitions.any((t) => t.leter.isEmpty);
    steps.add(ConversionStep(
      title: conEpsilon ? 'AFN-ε' : 'Entrada',
      description: 'El autómata tal como lo definiste: '
          '${_estados(input.states.length)}.',
      automata: input,
    ));
  }
  if (nfa != null) {
    final origen = thompson ?? input;
    final omitidos =
        origen == null ? 0 : origen.states.length - nfa.states.length;
    steps.add(ConversionStep(
      title: 'AFN',
      description:
          'Eliminación de transiciones ε: desde cada estado se calcula su '
          'cerradura-ε (los estados a los que llega sin consumir símbolos) y '
          'se conecta directamente con lo que esa cerradura alcanza al leer '
          'cada símbolo. Un estado es final si su cerradura-ε contiene un '
          'estado final.'
          '${omitidos > 0 ? ' Solo se conservan los estados a los que se llega leyendo un símbolo (y el inicial): se omiten ${omitidos == 1 ? '1 estado' : '$omitidos estados'}.' : ''}',
      automata: soloAlcanzables(nfa),
    ));
  }

  final (dfaConLetras, leyenda) = conLetras(dfa);
  final tieneVacio = dfa.states.contains('[]');
  steps.add(ConversionStep(
    title: 'AFD',
    description:
        'Construcción de subconjuntos: cada estado del AFD representa un '
        'conjunto de estados del AFN, partiendo del estado inicial y '
        'siguiendo cada símbolo. Es final si contiene algún estado final.'
        '${tieneVacio ? ' ∅ es el estado de error: una vez ahí, ninguna cadena se acepta.' : ''}',
    automata: dfaConLetras,
    legend: leyenda,
  ));

  final fusionados = dfa.states.length - dfaMin.states.length;
  steps.add(ConversionStep(
    title: 'AFD mínimo',
    description:
        'Minimización: se agrupan los estados equivalentes (los que aceptan '
        'exactamente las mismas cadenas) separando primero finales de no '
        'finales y dividiendo los grupos hasta que no cambien. '
        '${fusionados > 0 ? 'De ${dfa.states.length} estados quedan ${dfaMin.states.length}.' : 'El AFD ya era mínimo.'}',
    automata: dfaMin,
  ));

  final sinError = dfaMin.states.length - result.states.length;
  steps.add(ConversionStep(
    title: 'Final',
    description: sinError > 0
        ? 'Se elimina el estado de error (sumidero) y se renombran los '
            'estados como q0, q1, …. Este es el autómata resultante.'
        : 'No hay estado de error que eliminar; se renombran los estados '
            'como q0, q1, …. Este es el autómata resultante.',
    automata: result,
  ));
  return steps;
}

String _estados(int n) => n == 1 ? '1 estado' : '$n estados';

/// Copy of [a] keeping only states reachable from the initial state.
Automata soloAlcanzables(Automata a) {
  final alcanzados = <String>{a.initialState};
  final pendientes = [a.initialState];
  while (pendientes.isNotEmpty) {
    final q = pendientes.removeLast();
    for (final t in a.transitions) {
      if (t.qinput != q) continue;
      for (final siguiente in t.qouput) {
        if (alcanzados.add(siguiente)) pendientes.add(siguiente);
      }
    }
  }
  final copia = a.copia();
  return Automata(
    states: [for (final q in copia.states) if (alcanzados.contains(q)) q],
    alphabet: copia.alphabet,
    finalStates: [
      for (final q in copia.finalStates) if (alcanzados.contains(q)) q,
    ],
    initialState: copia.initialState,
    transitions: [
      for (final t in copia.transitions)
        if (alcanzados.contains(t.qinput)) t,
    ],
  );
}

/// Renames the subset-named states of a DFA from [Automata.convertirDFA]
/// (`[1, 3, 5]`) to `A, B, C…` (`∅` for the empty set), returning the new
/// automaton and the legend `A → {1, 3, 5}`.
(Automata, Map<String, String>) conLetras(Automata dfa) {
  final nombres = <String, String>{};
  final leyenda = <String, String>{};
  var siguiente = 0;
  for (final q in dfa.states) {
    if (q == '[]') {
      nombres[q] = '∅';
      continue;
    }
    final nombre = _letra(siguiente++);
    nombres[q] = nombre;
    leyenda[nombre] = '{${ordenNatural(q.substring(1, q.length - 1).split(', ')).join(', ')}}';
  }
  String n(String q) => nombres[q] ?? q;
  return (
    Automata(
      states: [for (final q in dfa.states) n(q)],
      alphabet: [...dfa.alphabet],
      finalStates: {for (final q in dfa.finalStates) n(q)}.toList(),
      initialState: n(dfa.initialState),
      transitions: [
        for (final t in dfa.transitions)
          Transicion(
            qinput: n(t.qinput),
            leter: t.leter,
            // convertirDFA's targets are the subset's members; the DFA
            // state they denote is the whole list.
            qouput: [n(t.qouput.toString())],
          ),
      ],
    ),
    leyenda,
  );
}

/// A, B, …, Z, AA, AB, …
String _letra(int i) {
  var s = '';
  var n = i;
  do {
    s = String.fromCharCode(65 + n % 26) + s;
    n = n ~/ 26 - 1;
  } while (n >= 0);
  return s;
}

/// Sorts numerically when every name is a number (`2` before `10`),
/// alphabetically otherwise.
List<String> ordenNatural(List<String> nombres) {
  final numeros = nombres.map(int.tryParse).toList();
  if (numeros.every((n) => n != null)) {
    return [for (final n in numeros..sort()) '$n'];
  }
  return [...nombres]..sort();
}
