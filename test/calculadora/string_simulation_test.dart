import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/models/string_simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  const regexes = ['(a+b)*abb', 'a*+b*', '(ab)*', 'a(b+c)*a'];

  for (final regex in regexes) {
    test('simulation agrees with validarCadena for $regex', () {
      final automata = AutomatonViewModel.fromRegex(regex).automata;
      // Include a symbol outside the alphabet to cover that branch too.
      for (final s in allStrings([...automata.alphabet, 'x'], 5)) {
        final sim = Simulacion.de(automata, s);
        expect(sim.aceptada, automata.validarCadena(s, automata),
            reason: '"$s"');
        // Each recorded step follows an actual transition.
        for (var k = 1; k <= sim.ultimoPaso; k++) {
          final t = sim.transicionEn(k)!;
          expect(
              automata.getTrasiciones(t.desde, t.simbolo)?.qouput.first,
              t.hacia);
        }
      }
    });
  }

  group('(a+b)*abb', () {
    final automata = AutomatonViewModel.fromRegex('(a+b)*abb').automata;

    test('accepted run reads every symbol and ends in a final state', () {
      final sim = Simulacion.de(automata, 'aabb');
      expect(sim.aceptada, isTrue);
      expect(sim.ultimoPaso, 4);
      expect(sim.posicionFallo, isNull);
      expect(sim.descripcion(0), startsWith('Inicio en q0'));
      expect(sim.descripcion(1), "Lee 'a': q0 → q1.");
      expect(sim.descripcion(4), contains('se acepta'));
    });

    test('ends in a non-final state', () {
      final sim = Simulacion.de(automata, 'ab');
      expect(sim.motivo, MotivoRechazo.estadoNoFinal);
      expect(sim.veredicto(), contains('no es final'));
    });

    test('symbol outside the alphabet stops the run where it appears', () {
      final sim = Simulacion.de(automata, 'abxb');
      expect(sim.motivo, MotivoRechazo.simboloFueraDelAlfabeto);
      expect(sim.posicionFallo, 2);
      expect(sim.ultimoPaso, 2);
      expect(sim.veredicto(), contains("'x' no pertenece al alfabeto"));
    });

    test('empty string', () {
      final sim = Simulacion.de(automata, '');
      expect(sim.ultimoPaso, 0);
      expect(sim.veredicto(), contains('cadena vacía se rechaza'));
    });
  });

  test('missing transition (dead state removed) is explained', () {
    final automata = AutomatonViewModel.fromRegex('ab').automata;
    final sim = Simulacion.de(automata, 'aa');
    expect(sim.motivo, MotivoRechazo.sinTransicion);
    expect(sim.posicionFallo, 1);
    expect(sim.veredicto(), contains('estado de error'));
  });
}
