import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/models/examples.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// What each example's description claims, as a predicate. Keeps the
/// student-facing descriptions honest.
final regexClaims = <String, bool Function(String)>{
  '(a+b)*abb': (s) => s.endsWith('abb'),
  '(a+b)*a(a+b)': (s) => s.length >= 2 && s[s.length - 2] == 'a',
  '(ab)*': (s) => RegExp(r'^(ab)*$').hasMatch(s),
  'a*b*': (s) => RegExp(r'^a*b*$').hasMatch(s),
  '(a+b)*aa(a+b)*': (s) => s.contains('aa'),
  'b*(ab*ab*)*': (s) => 'a'.allMatches(s).length.isEven,
  'a(b+c)*a': (s) =>
      s.length >= 2 &&
      s.startsWith('a') &&
      s.endsWith('a') &&
      !s.substring(1, s.length - 1).contains('a'),
  '(0+1)*1': (s) => s.endsWith('1'),
};

final automatonClaims = <String, bool Function(String)>{
  'AFN: terminan en "ab"': (s) => s.endsWith('ab'),
  'AFD con estados de más': (s) => 'a'.allMatches(s).length.isEven,
  'AFN-ε: solo a o solo b': (s) => RegExp(r'^(a*|b*)$').hasMatch(s),
  'AFN-ε: "ab" repetido': (s) => RegExp(r'^(ab)*$').hasMatch(s),
};

void main() {
  test('every regex example has a checked claim', () {
    expect(ejemplosRegex.map((e) => e.expresion).toSet(),
        regexClaims.keys.toSet());
  });

  for (final ejemplo in ejemplosRegex) {
    test('regex example ${ejemplo.expresion}: "${ejemplo.descripcion}"', () {
      final vm = AutomatonViewModel.fromRegex(ejemplo.expresion);
      final claim = regexClaims[ejemplo.expresion]!;
      for (final s in allStrings(vm.automata.alphabet, 7)) {
        expect(vm.validarCadena(s), claim(s), reason: '"$s"');
      }
    });
  }

  test('every automaton example has a checked claim', () {
    expect(ejemplosAutomata.map((e) => e.nombre).toSet(),
        automatonClaims.keys.toSet());
  });

  for (final ejemplo in ejemplosAutomata) {
    test('automaton example ${ejemplo.nombre}', () {
      final input = ejemplo.construir();
      expect(input.transitions.any((t) => t.leter.isEmpty), ejemplo.conEpsilon,
          reason: 'conEpsilon must match the transitions');
      final vm = AutomatonViewModel.fromManualAutomaton(
        ejemplo.construir(),
        hasEpsilonTransitions: ejemplo.conEpsilon,
      );
      final claim = automatonClaims[ejemplo.nombre]!;
      for (final s in allStrings(['a', 'b'], 7)) {
        expect(vm.validarCadena(s), claim(s), reason: '"$s"');
      }
    });
  }

  test('"AFD con estados de más" really minimizes from 4 to 2 states', () {
    final ejemplo =
        ejemplosAutomata.firstWhere((e) => e.nombre == 'AFD con estados de más');
    final vm = AutomatonViewModel.fromManualAutomaton(ejemplo.construir(),
        hasEpsilonTransitions: false);
    expect(ejemplo.construir().states.length, 4);
    expect(vm.automata.states.length, 2);
  });
}
