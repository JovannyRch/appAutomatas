import 'package:automatas/calculadora/conversion_automatas.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/widgets/automaton/diagram_layout.dart';
import 'package:flutter_test/flutter_test.dart';

Transicion t(String from, String letter, List<String> to) =>
    Transicion(qinput: from, leter: letter, qouput: to);

void main() {
  const regexes = ['a', '(a+b)*abb', '(a+b)*a(a+b)', 'a(b+c)*a', '(ab)*'];

  for (final regex in regexes) {
    group('layout of $regex', () {
      late Automata a;
      late DiagramLayout layout;
      setUp(() {
        a = AutomatonViewModel.fromRegex(regex).automata;
        layout = DiagramLayout.of(a);
      });

      test('places every state inside the canvas without overlaps', () {
        expect(layout.positions.keys.toSet(), a.states.toSet());
        const r = DiagramLayout.nodeRadius;
        final rect = Offset.zero & layout.size;
        for (final p in layout.positions.values) {
          expect(rect.deflate(r).contains(p), isTrue, reason: '$p');
        }
        final ps = layout.positions.values.toList();
        for (var i = 0; i < ps.length; i++) {
          for (var j = i + 1; j < ps.length; j++) {
            expect((ps[i] - ps[j]).distance, greaterThan(2 * r));
          }
        }
      });

      test('has one edge per (from, to) pair covering every transition', () {
        final pairs = {
          for (final tr in a.transitions)
            for (final to in tr.qouput) '${tr.qinput}->$to',
        };
        expect(layout.edges.map((e) => '${e.from}->${e.to}').toSet(), pairs);
        expect(layout.edges.length, pairs.length);
      });
    });
  }

  test('initial state is in the leftmost column', () {
    final a = AutomatonViewModel.fromRegex('(a+b)*abb').automata;
    final layout = DiagramLayout.of(a);
    final minX =
        layout.positions.values.map((p) => p.dx).reduce((x, y) => x < y ? x : y);
    expect(layout.positions[a.initialState]!.dx, minX);
  });

  test('merges parallel transitions into one label in alphabet order', () {
    final a = Automata(
      states: ['0', '1'],
      alphabet: ['a', 'b', 'c'],
      initialState: '0',
      finalStates: ['1'],
      transitions: [t('0', 'c', ['1']), t('0', 'a', ['1']), t('1', 'b', ['1'])],
    );
    final layout = DiagramLayout.of(a);
    final edge = layout.edges.firstWhere((e) => e.from == '0' && e.to == '1');
    expect(edge.label, 'a, c');
    expect(layout.edges.firstWhere((e) => e.from == '1').isLoop, isTrue);
  });

  test('in a two-way pair the forward edge is straight, the back edge bends',
      () {
    final a = Automata(
      states: ['0', '1'],
      alphabet: ['a', 'b'],
      initialState: '0',
      finalStates: ['1'],
      transitions: [t('0', 'a', ['1']), t('1', 'b', ['0'])],
    );
    final layout = DiagramLayout.of(a);
    final forward = layout.edges.firstWhere((e) => e.from == '0');
    final back = layout.edges.firstWhere((e) => e.from == '1');
    final rowY = layout.positions['0']!.dy;
    expect(forward.control.dy, closeTo(rowY, 0.001));
    expect((back.control.dy - rowY).abs(), greaterThan(20));
  });

  test('shows ε for epsilon transitions and lays out unreachable states', () {
    final a = Automata(
      states: ['0', '1', 'x'],
      alphabet: ['a', ''],
      initialState: '0',
      finalStates: ['1'],
      transitions: [t('0', '', ['1']), t('x', 'a', ['1'])],
    );
    final layout = DiagramLayout.of(a);
    expect(layout.edges.firstWhere((e) => e.from == '0').label, 'ε');
    expect(layout.positions.containsKey('x'), isTrue);
  });
}
