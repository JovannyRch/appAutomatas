import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/automaton_view_model.dart';
import '../../models/examples.dart';
import '../../theme/app_colors.dart';
import '../../widgets/layout/surface_card.dart';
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
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Convertir un autómata'),
        actions: [
          TextButton.icon(
            onPressed: _elegirEjemplo,
            icon: const Icon(Icons.lightbulb_outline_rounded),
            label: const Text('Ejemplos'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Convertir'),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Define el alfabeto, los estados y las transiciones. Puede ser '
            'un AFD, un AFN o un AFN-ε.',
            style: theme.bodyLarge,
          ),
          const SizedBox(height: 20),
          if (_errorText != null) _ErrorBanner(_errorText!),
          _Step(
            numero: 1,
            titulo: 'Alfabeto',
            detalle: 'Escribe los símbolos separados por comas.',
            child: _AlphabetEditor(
              symbols: _visibleAlfabeto,
              controller: _symbolController,
              onAdd: _addSymbols,
              onRemove: _removeSymbol,
            ),
          ),
          const SizedBox(height: 12),
          _Step(
            numero: 2,
            titulo: 'Estados',
            detalle: 'Se nombran q0, q1, … Marca el inicial y los finales.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Cantidad de estados',
                          style: TextStyle(
                              fontSize: 15, color: AppColors.body)),
                    ),
                    SizedBox(
                      width: 84,
                      child: TextField(
                        controller: _stateCountController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                        ),
                        onSubmitted: _setStateCount,
                        onChanged: _setStateCount,
                      ),
                    ),
                  ],
                ),
                if (estados.isNotEmpty) ...[
                  const SizedBox(height: 12),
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
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Step(
            numero: 3,
            titulo: 'Transiciones',
            detalle: 'Toca una celda para elegir a qué estados lleva.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Transiciones vacías (ε)'),
                  subtitle: const Text('Agrega una columna ε a la tabla.'),
                  value: hasEpsilonTransitions,
                  onChanged: _toggleEpsilon,
                ),
                const SizedBox(height: 4),
                if (estados.isNotEmpty && alfabeto.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _EditableTransitionGrid(
                      estados: estados,
                      alfabeto: alfabeto,
                      estadoInicial: estadoInicial,
                      estadosFinales: estadosFinales,
                      ts: _ts,
                      onCellTap: _editCell,
                    ),
                  )
                else
                  Text(
                    'La tabla aparece cuando hay al menos un símbolo y un '
                    'estado.',
                    style: theme.bodyMedium,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A numbered block of the form, in a soft card.
class _Step extends StatelessWidget {
  const _Step({
    required this.numero,
    required this.titulo,
    required this.detalle,
    required this.child,
  });

  final int numero;
  final String titulo;
  final String detalle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                child: Text('$numero',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Text(titulo, style: theme.titleMedium),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(detalle, style: theme.bodyMedium),
          ),
          const SizedBox(height: 14),
          child,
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
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: AppColors.errorDeep)),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  hintText: 'a, b, c',
                  isDense: true,
                ),
                onSubmitted: (_) => onAdd(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Agregar símbolos',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.add_rounded),
              onPressed: onAdd,
            ),
          ],
        ),
        if (symbols.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final symbol in symbols)
                InputChip(
                  label: Text(symbol,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentDeep)),
                  backgroundColor: AppColors.accentSoft,
                  side: BorderSide.none,
                  deleteIconColor: AppColors.accentDeep,
                  deleteButtonTooltipMessage: 'Quitar $symbol',
                  onDeleted: () => onRemove(symbol),
                ),
            ],
          ),
        ],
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

  static const _header = TextStyle(
    color: AppColors.muted,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline),
      ),
      child: RadioGroup<String>(
        groupValue: estadoInicial,
        onChanged: (value) => onInitialChange(value!),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  Expanded(child: Text('Estado', style: _header)),
                  SizedBox(
                      width: 72,
                      child: Text('Inicial',
                          textAlign: TextAlign.center, style: _header)),
                  SizedBox(
                      width: 72,
                      child: Text('Final',
                          textAlign: TextAlign.center, style: _header)),
                ],
              ),
            ),
            for (final q in estados) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(q,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                    ),
                    SizedBox(
                      width: 72,
                      child: Radio<String>(value: q),
                    ),
                    SizedBox(
                      width: 72,
                      child: Checkbox(
                        value: estadosFinales.contains(q),
                        onChanged: (value) => onFinalToggle(q, value!),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditableTransitionGrid extends StatelessWidget {
  const _EditableTransitionGrid({
    required this.estados,
    required this.alfabeto,
    required this.estadoInicial,
    required this.estadosFinales,
    required this.ts,
    required this.onCellTap,
  });

  final List<String> estados;
  final List<String> alfabeto;
  final String estadoInicial;
  final List<String> estadosFinales;
  final List<List<Transicion>> ts;
  final void Function(int stateIndex, int letterIndex) onCellTap;

  static const _cellSize = Size(76.0, 48.0);

  Widget _cell(
    String text, {
    bool header = false,
    VoidCallback? onTap,
    String? semantics,
  }) {
    final cell = Container(
      width: _cellSize.width,
      height: _cellSize.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: header ? AppColors.surfaceSoft : AppColors.canvas,
        border: Border.all(color: AppColors.hairline, width: 0.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: header ? AppColors.muted : AppColors.ink,
          fontSize: header ? 14 : 15,
          fontWeight: header ? FontWeight.w600 : FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
    if (onTap == null) return cell;
    return Semantics(
      button: true,
      label: semantics,
      child: InkWell(onTap: onTap, child: cell),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.hairline),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _cell('', header: true),
                for (final q in estados)
                  _cell(
                    '${q == estadoInicial ? '→ ' : ''}$q'
                    '${estadosFinales.contains(q) ? ' *' : ''}',
                    header: true,
                  ),
              ],
            ),
            for (var j = 0; j < alfabeto.length; j++)
              Column(
                children: [
                  _cell(alfabeto[j].isEmpty ? 'ε' : alfabeto[j], header: true),
                  for (var i = 0; i < estados.length; i++)
                    _cell(
                      ts[i][j].qouput.isEmpty
                          ? '+'
                          : ts[i][j].qouput.join(', '),
                      onTap: () => onCellTap(i, j),
                      semantics: 'Transición desde ${estados[i]} con '
                          '${alfabeto[j].isEmpty ? 'ε' : alfabeto[j]}',
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
