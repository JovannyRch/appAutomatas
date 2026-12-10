import 'dart:io';

import 'package:automatas/calculadora/conversion_automatas.dart';
import 'package:automatas/models/automaton_text_export.dart';
import 'package:automatas/models/automaton_view_model.dart';
import 'package:automatas/screens/results/automaton_results_screen.dart';
import 'package:automatas/widgets/automaton/diagram_export.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('transitionTableText', () {
    test('marks initial/final states and aligns columns', () {
      final a = AutomatonViewModel.fromRegex('(a+b)*abb').automata;
      final text = transitionTableText(a, titulo: 'ER: (a+b)*abb');
      final lines = text.split('\n');
      expect(lines.first, 'ER: (a+b)*abb');
      expect(text, contains('→ q0'));
      expect(text, contains(' *q3'));
      // Header, separator and one row per state share column positions.
      final table = lines.sublist(2, 2 + 2 + a.states.length);
      final bar = table.first.indexOf('|');
      for (final l in table.where((l) => !l.startsWith('-'))) {
        expect(l.indexOf('|'), bar, reason: l);
      }
    });

    test('NFA: ε column, target sets and empty cells', () {
      final a = Automata(
        states: ['0', '1'],
        alphabet: ['a'],
        initialState: '0',
        finalStates: ['1'],
        transitions: [
          Transicion(qinput: '0', leter: '', qouput: ['1']),
          Transicion(qinput: '0', leter: 'a', qouput: ['0', '1']),
        ],
      );
      final text = transitionTableText(a);
      expect(text, contains('ε'));
      expect(text, contains('{0, 1}'));
      expect(text, contains('—'));
    });
  });

  testWidgets('renderDiagramPng produces a PNG sized to the diagram',
      (tester) async {
    final a = AutomatonViewModel.fromRegex('(a+b)*abb').automata;
    final bytes = await tester
        .runAsync(() => renderDiagramPng(a, titulo: 'ER', pixelRatio: 1));
    expect(bytes, isNotNull);
    // PNG signature.
    expect(bytes!.sublist(0, 8),
        [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    // Width is stored big-endian at bytes 16..19.
    final width = bytes.buffer.asByteData().getUint32(16);
    expect(width, greaterThan(300));
    if (Platform.environment['EXPORT_PREVIEW'] != null) {
      File(Platform.environment['EXPORT_PREVIEW']!).writeAsBytesSync(bytes);
    }
  });

  testWidgets('share menu copies the transition table', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(MaterialApp(
      home: AutomatonResultsScreen(
        viewModel: AutomatonViewModel.fromRegex('(a+b)*abb'),
      ),
    ));
    await tester.tap(find.byTooltip('Compartir'));
    await tester.pumpAndSettle();
    expect(find.text('Compartir diagrama'), findsOneWidget);
    await tester.tap(find.text('Copiar tabla de transiciones'));
    await tester.pumpAndSettle();

    expect(copied, startsWith('ER: (a+b)*abb'));
    expect(find.text('Tabla de transiciones copiada'), findsOneWidget);
  });
}
