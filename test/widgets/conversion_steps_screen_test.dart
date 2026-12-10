import 'package:automatas/calculadora/conversion_automatas.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:automatas/screens/results/conversion_steps_screen.dart';
import 'package:automatas/widgets/automaton/transition_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('results → "Ver paso a paso" → navigate through the stages',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AutomatonResultsScreen(
        viewModel: AutomatonViewModel.fromRegex('(a+b)*abb'),
      ),
    ));
    await tester.tap(find.text('Ver paso a paso'));
    await tester.pumpAndSettle();

    expect(find.byType(ConversionStepsScreen), findsOneWidget);
    expect(find.text('1. AFN-ε'), findsOneWidget);
    expect(find.textContaining('Construcción de Thompson'), findsOneWidget);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Eliminación de transiciones ε'),
        findsOneWidget);

    await tester.tap(find.text('3. AFD'));
    await tester.pumpAndSettle();
    expect(find.text('Cada estado representa', skipOffstage: false),
        findsOneWidget);
    expect(find.text('Paso 3 de 5'), findsOneWidget);
  });

  testWidgets('transition table shows an ε column and merged NFA targets',
      (tester) async {
    final nfa = Automata(
      states: ['0', '1', '2'],
      alphabet: ['a'],
      initialState: '0',
      finalStates: ['2'],
      transitions: [
        Transicion(qinput: '0', leter: '', qouput: ['1']),
        Transicion(qinput: '0', leter: '', qouput: ['2']),
        Transicion(qinput: '1', leter: 'a', qouput: ['2']),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TransitionTable(automata: nfa)),
    ));
    expect(find.text('ε'), findsOneWidget);
    expect(find.text('{1, 2}'), findsOneWidget);
  });
}
