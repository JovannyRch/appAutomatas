import '../calculadora/conversion_automatas.dart';

/// A ready-made regular expression with a plain-language description of
/// the language it denotes.
class EjemploRegex {
  const EjemploRegex(this.expresion, this.descripcion);

  final String expresion;
  final String descripcion;
}

/// Classic textbook regexes, from simple to more interesting minimizations.
const ejemplosRegex = <EjemploRegex>[
  EjemploRegex('(a+b)*abb', 'Cadenas de a y b que terminan en "abb"'),
  EjemploRegex('(a+b)*a(a+b)', 'El penúltimo símbolo es "a"'),
  EjemploRegex('(ab)*', 'Repeticiones de "ab", incluida la cadena vacía'),
  EjemploRegex('a*b*', 'Algunas a seguidas de algunas b'),
  EjemploRegex('(a+b)*aa(a+b)*', 'Contienen "aa" en algún lugar'),
  EjemploRegex('b*(ab*ab*)*', 'Cantidad par de a'),
  EjemploRegex('a(b+c)*a', 'Empiezan y terminan con "a", con b y c en medio'),
  EjemploRegex('(0+1)*1', 'Números binarios impares'),
];

/// A ready-made automaton for the manual builder. States are named
/// `q0, q1, …` like the builder names them, and `''` is ε.
class EjemploAutomata {
  const EjemploAutomata({
    required this.nombre,
    required this.descripcion,
    required this.construir,
    this.conEpsilon = false,
  });

  final String nombre;
  final String descripcion;
  final bool conEpsilon;

  /// Builds a fresh copy each time (the builder edits what it loads).
  final Automata Function() construir;
}

Transicion _t(String desde, String letra, List<String> hacia) =>
    Transicion(qinput: desde, leter: letra, qouput: hacia);

final ejemplosAutomata = <EjemploAutomata>[
  EjemploAutomata(
    nombre: 'AFN: terminan en "ab"',
    descripcion: 'No determinista: desde q0 con "a" puede quedarse o avanzar. '
        'Mira cómo la construcción de subconjuntos lo vuelve determinista.',
    construir: () => Automata(
      states: ['q0', 'q1', 'q2'],
      alphabet: ['a', 'b'],
      initialState: 'q0',
      finalStates: ['q2'],
      transitions: [
        _t('q0', 'a', ['q0', 'q1']),
        _t('q0', 'b', ['q0']),
        _t('q1', 'b', ['q2']),
      ],
    ),
  ),
  EjemploAutomata(
    nombre: 'AFD con estados de más',
    descripcion: 'Acepta cadenas con cantidad par de a, pero usa 4 estados. '
        'La minimización lo reduce a 2.',
    construir: () => Automata(
      states: ['q0', 'q1', 'q2', 'q3'],
      alphabet: ['a', 'b'],
      initialState: 'q0',
      finalStates: ['q0', 'q2'],
      transitions: [
        _t('q0', 'a', ['q1']),
        _t('q0', 'b', ['q0']),
        _t('q1', 'a', ['q2']),
        _t('q1', 'b', ['q1']),
        _t('q2', 'a', ['q3']),
        _t('q2', 'b', ['q2']),
        _t('q3', 'a', ['q0']),
        _t('q3', 'b', ['q3']),
      ],
    ),
  ),
  EjemploAutomata(
    nombre: 'AFN-ε: solo a o solo b',
    descripcion: 'Con transiciones ε desde q0 elige una rama: acepta a* o b* '
        '(incluida la cadena vacía).',
    conEpsilon: true,
    construir: () => Automata(
      states: ['q0', 'q1', 'q2'],
      alphabet: ['', 'a', 'b'],
      initialState: 'q0',
      finalStates: ['q1', 'q2'],
      transitions: [
        _t('q0', '', ['q1', 'q2']),
        _t('q1', 'a', ['q1']),
        _t('q2', 'b', ['q2']),
      ],
    ),
  ),
  EjemploAutomata(
    nombre: 'AFN-ε: "ab" repetido',
    descripcion: 'Una vuelta con ε para repetir: acepta (ab)*.',
    conEpsilon: true,
    construir: () => Automata(
      states: ['q0', 'q1', 'q2'],
      alphabet: ['', 'a', 'b'],
      initialState: 'q0',
      finalStates: ['q0'],
      transitions: [
        _t('q0', 'a', ['q1']),
        _t('q1', 'b', ['q2']),
        _t('q2', '', ['q0']),
      ],
    ),
  ),
];
