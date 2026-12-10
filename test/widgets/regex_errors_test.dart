import 'package:automatas/screens/regex/regex_input_screen.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the specific error, points at it, clears on edit',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegexInputScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'a++b');
    await tester.tap(find.text('Convertir'));
    await tester.pumpAndSettle();

    expect(find.byType(AutomatonResultsScreen), findsNothing);
    expect(find.textContaining("Dos operadores seguidos: '++'"),
        findsOneWidget);
    expect(find.bySemanticsLabel('Error en el carácter 3: +'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.selection,
        const TextSelection(baseOffset: 2, extentOffset: 3));

    await tester.enterText(find.byType(TextField), 'a+b');
    await tester.pump();
    expect(find.textContaining('Dos operadores'), findsNothing);

    await tester.tap(find.text('Convertir'));
    await tester.pumpAndSettle();
    expect(find.byType(AutomatonResultsScreen), findsOneWidget);
  });

  testWidgets('"|" suggests "+" instead of building a wrong automaton',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegexInputScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a|b');
    await tester.tap(find.text('Convertir'));
    await tester.pumpAndSettle();
    expect(find.byType(AutomatonResultsScreen), findsNothing);
    expect(find.textContaining("Usa '+' para la unión"), findsOneWidget);
  });
}
