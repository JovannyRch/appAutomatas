import 'dart:math';

import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/models/regex_validation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  group('validarExpresion reports', () {
    // (input, part of the message, position)
    const casos = <(String, String, int?)>[
      ('', 'Escribe una expresión', null),
      ('   ', 'Escribe una expresión', null),
      ('a)', "no tiene un '('", 1),
      ('(ab', "Falta cerrar este '('", 0),
      ('(a(b)', "Falta cerrar este '('", 0),
      ('()', 'Paréntesis vacíos', 1),
      ('a+', "después de '+'", 1),
      ('a.', "después de '.'", 1),
      ('(a+)', "después de '+'", 2),
      ('+a', "antes de '+'", 0),
      ('(.a)', "antes de '.'", 1),
      ('a++b', "Dos operadores seguidos: '++'", 2),
      ('a.+b', "Dos operadores seguidos: '.+'", 2),
      ('*a', "'*' necesita algo antes", 0),
      ('(*a)', "'*' necesita algo antes", 1),
      ('a+*', "'*' necesita algo antes", 2),
      ('a|b', "Usa '+' para la unión", 1),
      ('aε', 'cadena vacía', 1),
      ('a?', "'?' no está disponible", 1),
      ('[ab]', 'usa ( ) para agrupar', 0),
      ('a-b', "'-' no es válido", 1),
      ('a + ', "después de '+'", 2),
    ];
    for (final (entrada, mensaje, posicion) in casos) {
      test('"$entrada"', () {
        final error = validarExpresion(entrada);
        expect(error, isNotNull);
        expect(error!.mensaje, contains(mensaje));
        expect(error.posicion, posicion);
      });
    }
  });

  group('validarExpresion accepts', () {
    for (final ok in [
      'a',
      '(a+b)*abb',
      'a**',
      '((a))',
      '(a)(b)',
      'a*(b)',
      'a . b + c',
      '(0+1)*1',
      'ñ+á',
    ]) {
      test('"$ok"', () => expect(validarExpresion(ok), isNull));
    }
  });

  test('spaces are ignored and dropped from the displayed expression', () {
    final vm = AutomatonViewModel.fromRegex(' (a + b) * ');
    expect(vm.sourceExpression, '(a+b)*');
    expect(vm.automata.alphabet, ['a', 'b']);
  });

  test('random expressions: accepted ⇒ converts to the right language', () {
    final random = Random(20261210);
    const piezas = ['a', 'b', '(', ')', '+', '.', '*', ' '];
    var aceptadas = 0;
    for (var n = 0; n < 3000; n++) {
      final texto = [
        for (var i = 0, len = 1 + random.nextInt(8); i < len; i++)
          piezas[random.nextInt(piezas.length)],
      ].join();
      if (validarExpresion(texto) != null) {
        expect(() => AutomatonViewModel.fromRegex(texto),
            throwsA(isA<RegexError>()));
        continue;
      }
      aceptadas++;
      final vm = AutomatonViewModel.fromRegex(texto);
      final oracle = oracleFor(normalizarExpresion(texto));
      for (final s in allStrings(['a', 'b'], 5)) {
        expect(vm.validarCadena(s), oracle.hasMatch(s),
            reason: 'regex "$texto", string "$s"');
      }
    }
    // Make sure the sample actually exercised the converter.
    expect(aceptadas, greaterThan(200));
  });
}
