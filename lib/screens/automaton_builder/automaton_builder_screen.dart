import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/automaton_view_model.dart';
import '../../models/examples.dart';
import '../../theme/app_colors.dart';
import '../../widgets/background/app_background.dart';
import '../../widgets/layout/section_title.dart';
import '../results/automaton_results_screen.dart';
import 'state_options_sheet.dart';

/// Builds a finite automaton by hand: alphabet, state count, which states
/// are initial/final, and a tap-to-edit transition table. Replaces the old
/// `automata_input.dart`, which used a comma-string dialog for the alphabet
/// and a bare number-entry dialog for the state count, and only surfaced
/// validation errors via a modal after tapping "Convertir".
class AutomatonBuilderScreen extends StatefulWidget {
  const AutomatonBuilderScreen({super.key});

  @override
  State<AutomatonBuilderScreen> createState() =>
      _AutomatonBuilderScreenState();
}

class _AutomatonBuilderScreenState extends State<AutomatonBuilderScreen> {
  final _symbolController = TextEditingController();
  final _stateCountController = TextEditingController(text: '0');

  List<String> alfabeto = [];
  List<String> estados = [];
  List<String> estadosFinales = [];
  String estadoInicial = '';
  bool hasEpsilonTransitions = false;
  List<List<Transicion>> _ts = [];
  String? _errorText;

  List<String> get _visibleAlfabeto =>
      alfabeto.where((a) => a.isNotEmpty).toList();

  @override
  void dispose() {
    _symbolController.dispose();
    _stateCountController.dispose();
    super.dispose();
  }

  void _rebuildTransitions() {
    _ts = [
      for (final _ in estados)
        [for (final _ in alfabeto) Transicion(qinput: '', leter: '', qouput: [])],
    ];
  }

  void _addSymbols() {
    final raw = _symbolController.text.trim();
    if (raw.isEmpty) return;
    final newSymbols = raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && !alfabeto.contains(s));
    setState(() {
      alfabeto.addAll(newSymbols);
      alfabeto.sort();
      _symbolController.clear();
      _rebuildTransitions();
    });
  }

  void _removeSymbol(String symbol) {
    setState(() {
      alfabeto.remove(symbol);
      _rebuildTransitions();
    });
  }

  void _toggleEpsilon(bool value) {
    setState(() {
      hasEpsilonTransitions = value;
      if (value) {
        if (!alfabeto.contains('')) alfabeto.add('');
      } else {
        alfabeto.remove('');
      }
      alfabeto.sort();
      _rebuildTransitions();
    });
  }

  bool get _tieneDatos =>
      _visibleAlfabeto.isNotEmpty ||
      estados.isNotEmpty ||
      _ts.any((row) => row.any((t) => t.qouput.isNotEmpty));

  Future<void> _elegirEjemplo() async {
    final ejemplo = await showModalBottomSheet<EjemploAutomata>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Ejemplos',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final e in ejemplosAutomata)
              ListTile(
                title: Text(e.nombre),
                subtitle: Text(e.descripcion),
                onTap: () => Navigator.pop(context, e),
              ),
          ],
        ),
      ),
    );
    if (ejemplo == null || !mounted) return;
    if (_tieneDatos) {
      final reemplazar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Reemplazar el autómata?'),
          content: const Text(
              'Se perderán los estados y transiciones que capturaste.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reemplazar'),
            ),
          ],
        ),
      );
      if (reemplazar != true || !mounted) return;
    }
    _cargar(ejemplo);
  }

  /// Loads [ejemplo] into the editor: alphabet, states, initial/final
  /// states and the transition table.
  void _cargar(EjemploAutomata ejemplo) {
    final a = ejemplo.construir();
    setState(() {
      hasEpsilonTransitions = ejemplo.conEpsilon;
      alfabeto = [
        ...a.alphabet.where((l) => l.isNotEmpty),
        if (ejemplo.conEpsilon) '',
      ]..sort();
      estados = [...a.states];
      estadosFinales = [...a.finalStates];
      estadoInicial = a.initialState;
      _stateCountController.text = '${estados.length}';
      _rebuildTransitions();
      for (final t in a.transitions) {
        final i = estados.indexOf(t.qinput);
        final j = alfabeto.indexOf(t.leter);
        if (i == -1 || j == -1) continue;
        _ts[i][j] = Transicion(
          qinput: t.qinput,
          leter: t.leter,
          qouput: [...t.qouput],
        );
      }
      _errorText = null;
    });
  }

  void _setStateCount(String raw) {
    final count = int.tryParse(raw);
    if (count == null || count < 0) return;
    setState(() {
      estados = [for (var i = 0; i < count; i++) 'q$i'];
      estadosFinales.removeWhere((q) => !estados.contains(q));
      if (!estados.contains(estadoInicial)) {
        estadoInicial = estados.isNotEmpty ? estados.first : '';
      }
      _rebuildTransitions();
    });
  }

  Future<void> _editCell(int stateIndex, int letterIndex) async {
    final current = _ts[stateIndex][letterIndex];
    final selected = await showStateOptionsSheet(
      context,
      fromState: estados[stateIndex],
      letter: alfabeto[letterIndex],
      estados: estados,
      initiallySelected: current.qouput,
    );
    if (selected == null) return;
    setState(() {
      _ts[stateIndex][letterIndex] = Transicion(
        qinput: estados[stateIndex],
        leter: alfabeto[letterIndex],
        qouput: selected,
      );
    });
  }

  void _submit() {
    if (_visibleAlfabeto.isEmpty) {
      setState(() => _errorText = 'Agrega al menos un símbolo al alfabeto');
      return;
    }
    if (estados.isEmpty) {
      setState(() => _errorText = 'Define al menos un estado');
      return;
    }
    if (estadosFinales.isEmpty) {
      setState(() => _errorText = 'Marca al menos un estado final');
      return;
    }
    final transitions = <Transicion>[
      for (final row in _ts)
        for (final t in row)
          if (t.qouput.isNotEmpty) t,
    ];
    if (transitions.isEmpty) {
      setState(() => _errorText = 'Agrega al menos una transición en la tabla');
      return;
    }

    final automata = Automata(
      alphabet: alfabeto,
      states: estados,
      finalStates: estadosFinales,
      initialState: estadoInicial,
      transitions: transitions,
    );
    final viewModel = AutomatonViewModel.fromManualAutomaton(
      automata,
      hasEpsilonTransitions: hasEpsilonTransitions,
    );
    setState(() => _errorText = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AutomatonResultsScreen(viewModel: viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submit,
        label: const Text('Convertir'),
        icon: const Icon(Icons.autorenew),
      ),
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.tall),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          onPressed: _elegirEjemplo,
                          icon: const Icon(Icons.lightbulb_outline),
                          label: const Text('Ejemplos'),
                        ),
                      ],
                    ),
                    Hero(
                      tag: 'automatas',
                      child: Material(
                        type: MaterialType.transparency,
                        child: Text(
                          'Conversiones',
                          style: TextStyle(
                            fontSize: MediaQuery.sizeOf(context).width * 0.09,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    const Text(
                      'Asigna la cantidad de estados, alfabeto y las transiciones.',
                      style: TextStyle(color: Colors.white70, fontSize: 15.0),
                    ),
                    const SizedBox(height: 24.0),
                    if (_errorText != null) _ErrorBanner(_errorText!),
                    const SectionTitle('Alfabeto'),
                    const SizedBox(height: 8.0),
                    _AlphabetEditor(
                      symbols: _visibleAlfabeto,
                      controller: _symbolController,
                      onAdd: _addSymbols,
                      onRemove: _removeSymbol,
                    ),
                    const SizedBox(height: 16.0),
                    Row(
                      children: [
                        const Expanded(
                          child: SectionTitle('¿Tiene transiciones vacías?'),
                        ),
                        Switch(
                          value: hasEpsilonTransitions,
                          activeThumbColor: AppColors.orange,
                          onChanged: _toggleEpsilon,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                    Row(
                      children: [
                        const SectionTitle('# de estados'),
                        const SizedBox(width: 16.0),
                        SizedBox(
                          width: 70,
                          child: TextField(
                            controller: _stateCountController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(isDense: true),
                            onSubmitted: _setStateCount,
                            onChanged: _setStateCount,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                    if (estados.isNotEmpty)
                      _StatesConfigTable(
                        estados: estados,
                        estadosFinales: estadosFinales,
                        estadoInicial: estadoInicial,
                        onFinalToggle: (q, isFinal) {
                          setState(() {
                            if (isFinal) {
                              estadosFinales.add(q);
                            } else {
                              estadosFinales.remove(q);
                            }
                          });
                        },
                        onInitialChange: (q) {
                          setState(() => estadoInicial = q);
                        },
                      ),
                    const SizedBox(height: 24.0),
                    const SectionTitle('Tabla de transiciones'),
                    const SizedBox(height: 12.0),
                    if (estados.isNotEmpty && alfabeto.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _EditableTransitionGrid(
                          estados: estados,
                          alfabeto: alfabeto,
                          ts: _ts,
                          onCellTap: _editCell,
                        ),
                      ),
                    const SizedBox(height: 130.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.redAccent),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _AlphabetEditor extends StatelessWidget {
  const _AlphabetEditor({
    required this.symbols,
    required this.controller,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> symbols;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (symbols.isNotEmpty)
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: [
              for (final symbol in symbols)
                Chip(
                  label: Text(symbol),
                  backgroundColor: AppColors.orange,
                  labelStyle: const TextStyle(color: Colors.white),
                  deleteIconColor: Colors.white,
                  onDeleted: () => onRemove(symbol),
                ),
            ],
          ),
        const SizedBox(height: 8.0),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'a,b,c',
                  hintStyle: TextStyle(color: Colors.white38),
                  isDense: true,
                ),
                onSubmitted: (_) => onAdd(),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.orange),
              onPressed: onAdd,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatesConfigTable extends StatelessWidget {
  const _StatesConfigTable({
    required this.estados,
    required this.estadosFinales,
    required this.estadoInicial,
    required this.onFinalToggle,
    required this.onInitialChange,
  });

  final List<String> estados;
  final List<String> estadosFinales;
  final String estadoInicial;
  final void Function(String q, bool isFinal) onFinalToggle;
  final ValueChanged<String> onInitialChange;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<String>(
      groupValue: estadoInicial,
      onChanged: (value) => onInitialChange(value!),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SectionTitle('Estado'),
              SectionTitle('¿Es final?'),
              SectionTitle('¿Es inicial?'),
            ],
          ),
          for (final q in estados)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(q, style: const TextStyle(color: Colors.white, fontSize: 18.0)),
                Switch(
                  value: estadosFinales.contains(q),
                  activeThumbColor: AppColors.orange,
                  onChanged: (value) => onFinalToggle(q, value),
                ),
                Radio<String>(value: q, activeColor: AppColors.orange),
              ],
            ),
        ],
      ),
    );
  }
}

class _EditableTransitionGrid extends StatelessWidget {
  const _EditableTransitionGrid({
    required this.estados,
    required this.alfabeto,
    required this.ts,
    required this.onCellTap,
  });

  final List<String> estados;
  final List<String> alfabeto;
  final List<List<Transicion>> ts;
  final void Function(int stateIndex, int letterIndex) onCellTap;

  static const _cellSize = Size(80.0, 50.0);

  Widget _cell(String text) {
    return Container(
      width: _cellSize.width,
      height: _cellSize.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: Colors.white24)),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 16.0),
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            _cell(''),
            for (final q in estados) _cell(q),
          ],
        ),
        for (var j = 0; j < alfabeto.length; j++)
          Column(
            children: [
              _cell(alfabeto[j].isEmpty ? 'ε' : alfabeto[j]),
              for (var i = 0; i < estados.length; i++)
                GestureDetector(
                  onTap: () => onCellTap(i, j),
                  child: _cell(ts[i][j]
                      .qouput
                      .toString()
                      .replaceAll('[', '')
                      .replaceAll(']', '')),
                ),
            ],
          ),
      ],
    );
  }
}
