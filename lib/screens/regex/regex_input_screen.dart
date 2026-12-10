import 'package:flutter/material.dart';

import '../../models/automaton_view_model.dart';
import '../../models/examples.dart';
import '../../models/regex_history.dart';
import '../../models/regex_validation.dart';
import '../../theme/app_colors.dart';
import '../../widgets/background/app_background.dart';
import '../../widgets/layout/section_title.dart';
import '../results/automaton_results_screen.dart';

/// Regex input. Fixes two bugs from the old `er_input_screen.dart`:
/// the "?" help icon used to just append a literal "?" character to the
/// text field, and a malformed expression (e.g. unbalanced parentheses)
/// threw unguarded inside `Expresion.evaluar` instead of showing an error.
class RegexInputScreen extends StatefulWidget {
  const RegexInputScreen({super.key});

  @override
  State<RegexInputScreen> createState() => _RegexInputScreenState();
}

class _RegexInputScreenState extends State<RegexInputScreen> {
  final _controller = TextEditingController();
  /// The last validation error and the text it refers to.
  (RegexError, String)? _error;
  RegexHistory? _history;
  List<String> _recientes = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final RegexHistory history;
    try {
      history = await RegexHistory.load();
    } catch (_) {
      return; // Storage unavailable: the screen works without "Recientes".
    }
    if (!mounted) return;
    setState(() {
      _history = history;
      _recientes = history.entries;
    });
  }

  Future<void> _remember(String expresion) async {
    final history = _history;
    if (history == null) return;
    await history.add(expresion);
    if (mounted) setState(() => _recientes = history.entries);
  }

  Future<void> _clearHistory() async {
    await _history?.clear();
    if (mounted) setState(() => _recientes = const []);
  }

  /// Fills the field with [expresion] and converts it right away.
  void _usar(String expresion) {
    _controller.text = expresion;
    _submit();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text;
    try {
      final viewModel = AutomatonViewModel.fromRegex(text);
      setState(() => _error = null);
      _remember(viewModel.sourceExpression!);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AutomatonResultsScreen(viewModel: viewModel),
        ),
      );
    } on RegexError catch (error) {
      setState(() => _error = (error, text));
      final pos = error.posicion;
      if (pos != null) {
        // Put the cursor on the offending character.
        _controller.selection =
            TextSelection(baseOffset: pos, extentOffset: pos + 1);
      }
    } catch (_) {
      // The validator should catch everything the engine rejects; keep a
      // generic fallback so a missed case never crashes the screen.
      setState(() => _error = (
            const RegexError(
                'No se pudo convertir esta expresión. Revisa su escritura.',
                null),
            text,
          ));
    }
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Operadores', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12.0),
            const _OperatorRow(operador: '+', info: 'Unión o alternativa'),
            const _OperatorRow(operador: '.', info: 'Concatenación'),
            const _OperatorRow(operador: '*', info: 'Cierre u operación estrella'),
            const SizedBox(height: 16.0),
            const Text('Ejemplo: (a+b)*.c acepta cualquier combinación de "a" '
                'y "b" seguida de una "c".'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.hero),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Hero(
                      tag: 'er',
                      child: Material(
                        type: MaterialType.transparency,
                        child: Text(
                          'Expresiones Regulares',
                          style: TextStyle(
                            fontSize: MediaQuery.sizeOf(context).width * 0.07,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24.0),
                    const _OperatorRow(operador: '+', info: 'Unión o alternativa'),
                    const _OperatorRow(operador: '.', info: 'Concatenación'),
                    const _OperatorRow(
                        operador: '*', info: 'Cierre u operación estrella'),
                    const SizedBox(height: 32.0),
                    TextField(
                      controller: _controller,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      cursorColor: Colors.white,
                      decoration: InputDecoration(
                        hintText: 'Escriba aquí la expresión regular',
                        hintStyle: const TextStyle(color: Colors.white70),
                        errorText: _error?.$1.mensaje,
                        errorMaxLines: 3,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.help_outline, color: Colors.white),
                          onPressed: _showHelp,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          borderSide: const BorderSide(color: AppColors.orange),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          borderSide: const BorderSide(color: AppColors.orange),
                        ),
                      ),
                      onSubmitted: (_) => _submit(),
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                    ),
                    if (_error case (final error, final texto)
                        when error.posicion != null)
                      _ErrorPointer(texto: texto, posicion: error.posicion!),
                    const SizedBox(height: 20.0),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 14.0),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.autorenew),
                        label: const Text('Convertir'),
                      ),
                    ),
                    if (_recientes.isNotEmpty) ...[
                      const SizedBox(height: 28.0),
                      Row(
                        children: [
                          const Expanded(child: SectionTitle('Recientes')),
                          TextButton(
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.white70),
                            onPressed: _clearHistory,
                            child: const Text('Borrar'),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final r in _recientes)
                            ActionChip(
                              avatar: const Icon(Icons.history, size: 18),
                              label: Text(r),
                              onPressed: () => _usar(r),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 28.0),
                    const SectionTitle('Ejemplos'),
                    const SizedBox(height: 8.0),
                    for (final ejemplo in ejemplosRegex)
                      _ExampleTile(
                        ejemplo: ejemplo,
                        onTap: () => _usar(ejemplo.expresion),
                      ),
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

class _OperatorRow extends StatelessWidget {
  const _OperatorRow({required this.operador, required this.info});

  final String operador;
  final String info;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              operador,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12.0),
          Text(
            info,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.0,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({required this.ejemplo, required this.onTap});

  final EjemploRegex ejemplo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withValues(alpha: 0.08),
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        onTap: onTap,
        title: Text(
          ejemplo.expresion,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        subtitle: Text(
          ejemplo.descripcion,
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.orange),
      ),
    );
  }
}

/// The expression as typed with the offending character highlighted, so
/// the error message has a visible anchor.
class _ErrorPointer extends StatelessWidget {
  const _ErrorPointer({required this.texto, required this.posicion});

  final String texto;
  final int posicion;

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.bold,
      letterSpacing: 1.5,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Center(
        child: Text.rich(
          TextSpan(
            style: base,
            children: [
              TextSpan(text: texto.substring(0, posicion)),
              TextSpan(
                text: texto[posicion],
                style: const TextStyle(
                  backgroundColor: Colors.redAccent,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                ),
              ),
              TextSpan(text: texto.substring(posicion + 1)),
            ],
          ),
          semanticsLabel: 'Error en el carácter ${posicion + 1}: '
              '${texto[posicion]}',
        ),
      ),
    );
  }
}
