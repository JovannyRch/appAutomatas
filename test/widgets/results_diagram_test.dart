import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/screens/results/automaton_diagram_screen.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:automatas/widgets/automaton/automaton_diagram.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('results screen shows the diagram and opens it full screen',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AutomatonResultsScreen(
        viewModel: AutomatonViewModel.fromRegex('(a+b)*abb'),
      ),
    ));

    expect(find.byType(AutomatonDiagram), findsOneWidget);

    await tester.tap(find.text('Toca para ampliar'));
    await tester.pumpAndSettle();

    expect(find.byType(AutomatonDiagramScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
