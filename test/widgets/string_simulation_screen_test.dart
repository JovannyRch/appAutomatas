import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:automatas/screens/results/string_simulation_screen.dart';
import 'package:automatas/widgets/automaton/automaton_diagram.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Evaluar Cadena → Simular paso a paso → step and play',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AutomatonResultsScreen(
        viewModel: AutomatonViewModel.fromRegex('(a+b)*abb'),
      ),
    ));

    await tester.tap(find.text('Evaluar Cadena'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abb');
    await tester.tap(find.text('Simular paso a paso'));
    await tester.pumpAndSettle();

    expect(find.byType(StringSimulationScreen), findsOneWidget);
    expect(find.textContaining('Inicio en q0'), findsOneWidget);
    AutomatonDiagram diagram() =>
        tester.widget<AutomatonDiagram>(find.byType(AutomatonDiagram));
    expect(diagram().highlightedState, 'q0');
    expect(diagram().highlightedEdge, isNull);

    await tester.tap(find.byTooltip('Paso siguiente'));
    await tester.pump();
    expect(find.text("Lee 'a': q0 → q1."), findsOneWidget);
    expect(diagram().highlightedState, 'q1');
    expect(diagram().highlightedEdge, ('q0', 'q1'));

    // Play runs to the end on its own and stops there.
    await tester.tap(find.bySemanticsLabel('Reproducir'));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('ACEPTADA'), findsOneWidget);
    expect(find.bySemanticsLabel('Reproducir'), findsOneWidget);
  });

  testWidgets('"Solo validar" keeps the quick result dialog', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AutomatonResultsScreen(
        viewModel: AutomatonViewModel.fromRegex('(a+b)*abb'),
      ),
    ));
    await tester.tap(find.text('Evaluar Cadena'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ab');
    await tester.tap(find.text('Solo validar'));
    await tester.pumpAndSettle();
    expect(find.text('INVÁLIDO'), findsOneWidget);
  });

  testWidgets('rejected run shows the reason', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StringSimulationScreen(
        automata: AutomatonViewModel.fromRegex('ab').automata,
        cadena: 'aa',
      ),
    ));
    await tester.tap(find.byTooltip('Final'));
    await tester.pump();
    expect(find.text('RECHAZADA'), findsOneWidget);
    expect(find.textContaining('estado de error'), findsOneWidget);
  });
}
