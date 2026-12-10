import 'package:automatas/main.dart';
import 'package:automatas/screens/automaton_builder/automaton_builder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home shows the brand, the regex input and the tools',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Autómatas'), findsOneWidget);
    expect(find.text('De expresión regular a autómata mínimo'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Expresión regular'), findsOneWidget);
    expect(find.text('Convertir un autómata'), findsOneWidget);
  });

  testWidgets('no contact or developer screen is reachable', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.info_outline), findsNothing);
    expect(find.textContaining('@'), findsNothing);
    expect(find.textContaining('Creado por'), findsNothing);
  });

  testWidgets('"Convertir un autómata" opens the builder', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Convertir un autómata'));
    await tester.pumpAndSettle();
    expect(find.byType(AutomatonBuilderScreen), findsOneWidget);
  });

  testWidgets('syntax help explains the operators', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cómo escribir expresiones'));
    await tester.pumpAndSettle();
    expect(find.text('Estrella de Kleene'), findsWidgets);
    expect(find.text('Precedencia'), findsOneWidget);
  });
}
