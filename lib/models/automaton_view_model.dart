import '../calculadora/conversion_automatas.dart';
import '../calculadora/rexpresion.dart';

/// The infix regex operators/precedence table, hoisted out of the old
/// `ResultsER` widget fields into one place shared by parsing and display.
const List<String> regexOperators = ['*', '.', '+', '(', ')'];
const Map<String, int> regexPrecedence = {
  '*': 2,
  '.': 1,
  '+': 0,
  '(': -1,
  ')': -2,
};

/// Wraps a fully-reduced [Automata] for the results screen. Built by the
/// *input* screen before navigating, not inside the results screen's
/// constructor — the old `ResultsER`/`AutomataResults` screens ran the
/// whole NFA -> DFA -> minimized pipeline as a side effect of being
/// constructed, including `ResultsER` mutating the caller's alphabet list.
class AutomatonViewModel {
  AutomatonViewModel({required this.automata, this.sourceExpression});

  /// Builds the view-model for a hand-built automaton (`automaton_builder`
  /// screen), optionally containing epsilon-transitions.
  factory AutomatonViewModel.fromManualAutomaton(
    Automata input, {
    required bool hasEpsilonTransitions,
  }) {
    input.alphabet.remove('');
    final nfa =
        hasEpsilonTransitions ? Automata.thompsonToNFA(input) : input;
    final dfa = Automata.convertirDFA(nfa);
    final dfaMin = Automata.minimizar(dfa);
    final reduced = Automata.renombrarChidoLosEstados(
      Automata.eliminarEstadoVacio(dfaMin),
    );
    return AutomatonViewModel(automata: reduced);
  }

  /// Builds the view-model for a regular expression, running it through
  /// [Expresion]'s Thompson -> NFA -> DFA -> minimized pipeline. Throws if
  /// `rawExpression` is malformed (e.g. unbalanced parentheses) — callers
  /// should catch this and show an inline error rather than navigating.
  factory AutomatonViewModel.fromRegex(String rawExpression) {
    final formatted =
        Expresion.formatExpresion(rawExpression, regexOperators);
    final expresion = Expresion(
      infija: formatted,
      operadores: regexOperators,
      precedencia: regexPrecedence,
    );
    return AutomatonViewModel(
      automata: expresion.dfaMinSinVacio,
      sourceExpression: rawExpression,
    );
  }

  final Automata automata;
  final String? sourceExpression;

  bool validarCadena(String cadena) =>
      automata.validarCadena(cadena, automata);
}
