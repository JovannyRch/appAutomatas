import 'package:automatas/models/regex_history.dart';
import 'package:automatas/screens/automaton_builder/automaton_builder_screen.dart';
import 'package:automatas/screens/home/home_screen.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('RegexHistory', () {
    test('keeps newest first, without duplicates, up to the limit', () async {
      final history = await RegexHistory.load();
      for (var i = 0; i < RegexHistory.maxEntries + 3; i++) {
        await history.add('a$i');
      }
      await history.add('a5');
      expect(history.entries.first, 'a5');
      expect(history.entries.length, RegexHistory.maxEntries);
      expect(history.entries.where((e) => e == 'a5').length, 1);

      await history.clear();
      expect(history.entries, isEmpty);
    });
  });

  testWidgets('tapping a regex example converts it and records it',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('Recientes'), findsNothing);

    // Tap the description: the expression itself is also the field's hint.
    final example = find.text('Cadenas de a y b que terminan en "abb"');
    await tester.scrollUntilVisible(example, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(example);
    await tester.pumpAndSettle();
    expect(find.byType(AutomatonResultsScreen), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Recientes'), -200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Recientes'), findsOneWidget);
    final history = await RegexHistory.load();
    expect(history.entries, ['(a+b)*abb']);
  });

  testWidgets('history from a previous session is shown', (tester) async {
    SharedPreferences.setMockInitialValues({
      'regex_history': ['a*b', '(ab)*'],
    });
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();
    expect(find.text('Recientes'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'a*b'), findsOneWidget);

    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('Recientes'), findsNothing);
  });

  testWidgets('loading an automaton example fills the builder', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AutomatonBuilderScreen()));

    await tester.tap(find.text('Ejemplos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AFD con estados de más'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Convertir'));
    await tester.pumpAndSettle();

    final results = tester
        .widget<AutomatonResultsScreen>(find.byType(AutomatonResultsScreen));
    expect(results.viewModel.automata.states.length, 2);
  });

  testWidgets('loading over existing input asks before replacing',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AutomatonBuilderScreen()));
    await tester.tap(find.text('Ejemplos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AFN: terminan en "ab"'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ejemplos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AFN-ε: solo a o solo b'));
    await tester.pumpAndSettle();
    expect(find.text('¿Reemplazar el autómata?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Convertir'));
    await tester.pumpAndSettle();
    final results = tester
        .widget<AutomatonResultsScreen>(find.byType(AutomatonResultsScreen));
    // Still the first example: (a+b)*ab needs 3 states.
    expect(results.viewModel.validarCadena('aab'), isTrue);
    expect(results.viewModel.validarCadena(''), isFalse);
  });
}
