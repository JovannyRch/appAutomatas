import 'package:flutter_test/flutter_test.dart';

import 'package:automatas/main.dart';

void main() {
  testWidgets('Home screen shows the title and both feature entry points',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Autómatas'), findsOneWidget);
    expect(find.text('Expresiones regulares'), findsOneWidget);
    expect(find.text('Conversiones'), findsOneWidget);
  });

  testWidgets('Tapping "Expresiones regulares" navigates to the regex input screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Expresiones regulares'));
    await tester.pumpAndSettle();

    expect(find.text('Expresiones Regulares'), findsOneWidget);
  });

  testWidgets('Tapping "Conversiones" navigates to the automaton builder screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Conversiones'));
    await tester.pumpAndSettle();

    expect(find.text('Asigna la cantidad de estados, alfabeto y las transiciones.'),
        findsOneWidget);
  });
}
