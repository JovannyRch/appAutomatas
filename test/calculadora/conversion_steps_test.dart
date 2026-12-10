import 'package:automatas/calculadora/conversion_automatas.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

Transicion t(String from, String letter, List<String> to) =>
    Transicion(qinput: from, leter: letter, qouput: to);

void main() {
  const regexes = ['a', 'ab', '(a+b)*abb', 'a*+b*', '(a+ab)*b', 'a(b+c)*a'];

  for (final regex in regexes) {
    test('every step of $regex accepts the language of the regex', () {
      final vm = AutomatonViewModel.fromRegex(regex);
      final oracle = oracleFor(regex);
      final alphabet = vm.automata.alphabet;
      for (final step in vm.steps) {
        final mismatches = [
          for (final s in allStrings(alphabet, 6))
            if (simulateNfa(step.automata, s) != oracle.hasMatch(s)) '"$s"',
        ];
        expect(mismatches, isEmpty,
            reason: '${step.title}: ${step.automata}');
      }
    });
  }

  test('regex flow shows the five stages in order', () {
    final vm = AutomatonViewModel.fromRegex('(a+b)*abb');
    expect(vm.steps.map((s) => s.title),
        ['AFN-ε', 'AFN', 'AFD', 'AFD mínimo', 'Final']);
    expect(vm.steps.last.automata.states, vm.automata.states);
  });

  test('Thompson states are numbered from 1 on every conversion', () {
    AutomatonViewModel.fromRegex('(a+b)*abb');
    final vm = AutomatonViewModel.fromRegex('a');
    expect(vm.steps.first.automata.states.toSet(), {'1', '2'});
  });

  test('minimized step keeps the dead state that the final step drops', () {
    final vm = AutomatonViewModel.fromRegex('ab');
    final min = vm.steps.firstWhere((s) => s.title == 'AFD mínimo').automata;
    expect(min.states.length, vm.automata.states.length + 1);
  });

  test('DFA step names states A, B, … with a legend of NFA subsets', () {
    final vm = AutomatonViewModel.fromRegex('(a+b)*abb');
    final dfa = vm.steps.firstWhere((s) => s.title == 'AFD');
    expect(dfa.automata.initialState, 'A');
    for (final q in dfa.automata.states) {
      if (q == '∅') continue;
      expect(dfa.legend[q], matches(RegExp(r'^\{[^{}]+\}$')), reason: q);
    }
    expect(dfa.automata.finalStates.toSet().length,
        dfa.automata.finalStates.length,
        reason: 'no duplicated final states');
    expect(determinismProblems(dfa.automata), isEmpty);
  });

  test('NFA step has no ε-transitions left', () {
    final vm = AutomatonViewModel.fromRegex('(a+b)*abb');
    expect(vm.steps[0].automata.transitions.any((t) => t.leter.isEmpty),
        isTrue);
    expect(vm.steps[1].automata.transitions.every((t) => t.leter.isNotEmpty),
        isTrue);
  });

  group('manual flow', () {
    Automata epsilonInput() => Automata(
          states: ['0', '1', '2'],
          alphabet: ['a', 'b', ''],
          initialState: '0',
          finalStates: ['1', '2'],
          transitions: [
            t('0', '', ['1', '2']),
            t('1', 'a', ['1']),
            t('2', 'b', ['2']),
          ],
        );

    test('with ε shows AFN-ε then AFN; without ε starts at Entrada', () {
      final withEps = AutomatonViewModel.fromManualAutomaton(epsilonInput(),
          hasEpsilonTransitions: true);
      expect(withEps.steps.map((s) => s.title),
          ['AFN-ε', 'AFN', 'AFD', 'AFD mínimo', 'Final']);

      final withoutEps = AutomatonViewModel.fromManualAutomaton(
        Automata(
          states: ['p', 'q'],
          alphabet: ['a'],
          initialState: 'p',
          finalStates: ['q'],
          transitions: [t('p', 'a', ['q'])],
        ),
        hasEpsilonTransitions: false,
      );
      expect(withoutEps.steps.map((s) => s.title),
          ['Entrada', 'AFD', 'AFD mínimo', 'Final']);
    });

    test('every step accepts the input automaton\'s language', () {
      final original = epsilonInput();
      final vm = AutomatonViewModel.fromManualAutomaton(epsilonInput(),
          hasEpsilonTransitions: true);
      for (final step in vm.steps) {
        for (final s in allStrings(['a', 'b'], 6)) {
          expect(simulateNfa(step.automata, s), simulateNfa(original, s),
              reason: '${step.title} on "$s"');
        }
      }
    });
  });
}
