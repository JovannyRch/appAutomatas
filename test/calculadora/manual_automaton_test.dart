import 'package:automatas/calculadora/conversion_automatas.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

Transicion t(String from, String letter, List<String> to) =>
    Transicion(qinput: from, leter: letter, qouput: to);

/// Builds a fresh input automaton each time (the pipeline mutates input).
typedef AutomatonFactory = Automata Function();

class Case {
  Case(this.name, this.build, {this.epsilon = false});
  final String name;
  final AutomatonFactory build;
  final bool epsilon;
}

final cases = <Case>[
  // NFA: strings over {a,b} ending in "ab".
  Case('NFA ends with ab', () => Automata(
        states: ['A', 'B', 'C'],
        alphabet: ['a', 'b'],
        initialState: 'A',
        finalStates: ['C'],
        transitions: [
          t('A', 'a', ['A', 'B']),
          t('A', 'b', ['A']),
          t('B', 'b', ['C']),
        ],
      )),
  // DFA with two equivalent final states that point at each other: the
  // minimal DFA for "a+" (one or more a's) has 2 states.
  Case('DFA with equivalent looping states', () => Automata(
        states: ['0', '1', '2'],
        alphabet: ['a'],
        initialState: '0',
        finalStates: ['1', '2'],
        transitions: [
          t('0', 'a', ['1']),
          t('1', 'a', ['2']),
          t('2', 'a', ['1']),
        ],
      )),
  // DFA: even number of a's, with redundant copies of both classes.
  Case('DFA even a\'s with redundant states', () => Automata(
        states: ['p', 'q', 'r', 's'],
        alphabet: ['a', 'b'],
        initialState: 'p',
        finalStates: ['p', 'r'],
        transitions: [
          t('p', 'a', ['q']),
          t('p', 'b', ['p']),
          t('q', 'a', ['r']),
          t('q', 'b', ['q']),
          t('r', 'a', ['s']),
          t('r', 'b', ['r']),
          t('s', 'a', ['p']),
          t('s', 'b', ['s']),
        ],
      )),
  // ε-NFA with two final states: a* + b*.
  Case('ε-NFA with several final states', () => Automata(
        states: ['0', '1', '2'],
        alphabet: ['a', 'b', ''],
        initialState: '0',
        finalStates: ['1', '2'],
        transitions: [
          t('0', '', ['1', '2']),
          t('1', 'a', ['1']),
          t('2', 'b', ['2']),
        ],
      ), epsilon: true),
  // ε-NFA where the first listed final state is listed *before* states
  // whose ε-closure reaches it.
  Case('ε-NFA final state listed first', () => Automata(
        states: ['f', 's', 'm'],
        alphabet: ['a', ''],
        initialState: 's',
        finalStates: ['f'],
        transitions: [
          t('s', 'a', ['m']),
          t('m', '', ['f']),
          t('f', 'a', ['s']),
        ],
      ), epsilon: true),
  // ε-cycle 0 → 1 → 2 → 0 plus a multi-target ε-transition.
  Case('ε-NFA with ε-cycle', () => Automata(
        states: ['0', '1', '2', '3'],
        alphabet: ['a', 'b', ''],
        initialState: '0',
        finalStates: ['3'],
        transitions: [
          t('0', '', ['1']),
          t('1', '', ['2', '0']),
          t('2', '', ['0']),
          t('2', 'a', ['3']),
          t('3', 'b', ['1']),
        ],
      ), epsilon: true),
];

void main() {
  for (final c in cases) {
    group(c.name, () {
      late AutomatonViewModel vm;
      late Automata original;
      setUp(() {
        original = c.build();
        vm = AutomatonViewModel.fromManualAutomaton(
          c.build(),
          hasEpsilonTransitions: c.epsilon,
        );
      });

      test('accepts the same language as the input automaton', () {
        final alphabet = original.alphabet.where((l) => l.isNotEmpty).toList();
        final mismatches = <String>[];
        for (final s in allStrings(alphabet, 7)) {
          final expected = simulateNfa(original, s);
          if (vm.validarCadena(s) != expected) {
            mismatches.add('"$s" expected $expected');
          }
        }
        expect(mismatches, isEmpty, reason: vm.automata.toString());
      });

      test('is deterministic', () {
        expect(determinismProblems(vm.automata), isEmpty,
            reason: vm.automata.toString());
      });

      test('is minimal', () {
        expect(vm.automata.states.length,
            minimalPartialStateCount(vm.automata),
            reason: vm.automata.toString());
      });
    });
  }

  test('does not mutate the caller\'s alphabet list', () {
    final alphabet = ['a', ''];
    final input = Automata(
      states: ['0', '1'],
      alphabet: alphabet,
      initialState: '0',
      finalStates: ['1'],
      transitions: [t('0', 'a', ['1'])],
    );
    AutomatonViewModel.fromManualAutomaton(input, hasEpsilonTransitions: true);
    expect(alphabet, ['a', '']);
  });
}
