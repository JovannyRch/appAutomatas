import 'package:automatas/calculadora/rexpresion.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Regexes in the app's syntax. Implicit concatenation is allowed because
/// [Expresion.formatExpresion] inserts the `.` operators.
const regexes = <String>[
  'a',
  'ab',
  'a+b',
  'a*',
  'a.b*',
  'a*b',
  '(a+b)*',
  '(a+b)*abb',
  '(a+b)*a(a+b)',
  'a*+b*',
  'b+a*',
  '(ab)*',
  '(a+b)(a+b)',
  'a(b+c)*a',
  '(a*b*)*',
  '((a+b)(a+b))*',
  'a*(b)',
  '(a)(b)',
  'a**',
  '(a+ab)*b',
];

void main() {
  group('Expresion.getPostfix', () {
    String postfix(String infix) => Expresion(
          infija: Expresion.formatExpresion(infix, regexOperators),
          operadores: regexOperators,
          precedencia: regexPrecedence,
        ).postfija;

    test('respects precedence: * > . > +', () {
      expect(postfix('a+b.c'), 'abc.+');
      expect(postfix('a.b*'), 'ab*.');
      expect(postfix('(a+b)*'), 'ab+*');
    });

    test('inserts implicit concatenation', () {
      expect(Expresion.formatExpresion('ab', regexOperators), 'a.b');
      expect(Expresion.formatExpresion('a*b', regexOperators), 'a*.b');
      expect(Expresion.formatExpresion('(a)b', regexOperators), '(a).b');
      expect(Expresion.formatExpresion('a(b)', regexOperators), 'a.(b)');
      expect(Expresion.formatExpresion('(a)(b)', regexOperators), '(a).(b)');
      expect(Expresion.formatExpresion('a*(b)', regexOperators), 'a*.(b)');
    });
  });

  group('regex → minimized DFA', () {
    for (final regex in regexes) {
      group(regex, () {
        late AutomatonViewModel vm;
        setUp(() => vm = AutomatonViewModel.fromRegex(regex));

        test('accepts exactly the language of the regex', () {
          final oracle = oracleFor(regex);
          final alphabet = regex
              .split('')
              .where((c) => !regexOperators.contains(c))
              .toSet()
              .toList();
          final mismatches = <String>[];
          for (final s in allStrings(alphabet, 7)) {
            if (vm.validarCadena(s) != oracle.hasMatch(s)) {
              mismatches.add('"$s" expected ${oracle.hasMatch(s)}');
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
  });

  test('rejects symbols outside the alphabet', () {
    final vm = AutomatonViewModel.fromRegex('(a+b)*');
    expect(vm.validarCadena('abc'), isFalse);
  });

  test('malformed regex throws instead of returning garbage', () {
    expect(() => AutomatonViewModel.fromRegex('(a+b'), throwsA(anything));
    expect(() => AutomatonViewModel.fromRegex('a+'), throwsA(anything));
  });
}
