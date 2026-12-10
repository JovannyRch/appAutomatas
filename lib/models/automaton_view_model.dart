import '../calculadora/conversion_automatas.dart';
import '../calculadora/rexpresion.dart';
import 'conversion_step.dart';
import 'regex_validation.dart';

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
  AutomatonViewModel({
    required this.automata,
    this.sourceExpression,
    this.steps = const [],
  });

  /// Builds the view-model for a hand-built automaton (`automaton_builder`
  /// screen), optionally containing epsilon-transitions.
  factory AutomatonViewModel.fromManualAutomaton(
    Automata input, {
    required bool hasEpsilonTransitions,
  }) {
    // Work on a copy: `input`'s lists belong to the builder screen, and
    // removing the ε ('') column from them used to desync its table after
    // navigating back.
    final copia = Automata(
      states: [...input.states],
      alphabet: [
        for (final letra in input.alphabet)
          if (letra.isNotEmpty) letra,
      ],
      finalStates: [...input.finalStates],
      initialState: input.initialState,
      transitions: [...input.transitions],
    );
    final nfa =
        hasEpsilonTransitions ? Automata.thompsonToNFA(copia) : copia;
    final dfa = Automata.convertirDFA(nfa);
    final dfaMin = Automata.minimizar(dfa);
    final reduced = Automata.renombrarChidoLosEstados(
      Automata.eliminarEstadoVacio(dfaMin),
    );
    return AutomatonViewModel(
      automata: reduced,
      steps: buildConversionSteps(
        input: copia,
        nfa: hasEpsilonTransitions ? nfa : null,
        dfa: dfa,
        dfaMin: dfaMin,
        result: reduced,
      ),
    );
  }

  /// Builds the view-model for a regular expression, running it through
  /// [Expresion]'s Thompson -> NFA -> DFA -> minimized pipeline.
  /// Whitespace is ignored. Throws a [RegexError] (message + position) for
  /// malformed input, before running the engine; callers show it inline
  /// rather than navigating.
  factory AutomatonViewModel.fromRegex(String rawExpression) {
    final error = validarExpresion(rawExpression);
    if (error != null) throw error;
    final expression = normalizarExpresion(rawExpression);
    final formatted = Expresion.formatExpresion(expression, regexOperators);
    final expresion = Expresion(
      infija: formatted,
      operadores: regexOperators,
      precedencia: regexPrecedence,
    );
    return AutomatonViewModel(
      automata: expresion.dfaMinSinVacio,
      sourceExpression: expression,
      steps: buildConversionSteps(
        thompson: expresion.thompson,
        nfa: expresion.nfa,
        dfa: expresion.dfa,
        dfaMin: expresion.dfaMin,
        result: expresion.dfaMinSinVacio,
      ),
    );
  }

  final Automata automata;
  final String? sourceExpression;

  /// Every stage of the conversion, for the step-by-step view.
  final List<ConversionStep> steps;

  bool validarCadena(String cadena) =>
      automata.validarCadena(cadena, automata);
}
