import 'package:flutter/material.dart';

import '../../models/automaton_view_model.dart';
import '../../models/examples.dart';
import '../../models/regex_history.dart';
import '../../models/regex_validation.dart';
import '../../theme/app_colors.dart';
import '../../widgets/layout/app_mark.dart';
import '../../widgets/layout/surface_card.dart';
import '../automaton_builder/automaton_builder_screen.dart';
import '../results/automaton_results_screen.dart';

/// Home: the regular-expression input right on the landing page (as in
/// BoolLab), recent expressions, the other tools and worked examples.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

  /// Inserts [texto] at the cursor (replacing any selection).
  void _insertar(String texto) {
    final value = _controller.value;
    final start =
        value.selection.isValid ? value.selection.start : value.text.length;
    final end =
        value.selection.isValid ? value.selection.end : value.text.length;
    _controller.value = TextEditingValue(
      text: value.text.replaceRange(start, end, texto),
      selection: TextSelection.collapsed(offset: start + texto.length),
    );
    if (_error != null) setState(() => _error = null);
  }

  void _openBuilder() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AutomatonBuilderScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 20,
        title: const Row(
          children: [
            AppMark(),
            SizedBox(width: 12),
            Flexible(
              child: Text('Autómatas', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cómo escribir expresiones',
            onPressed: () => showSyntaxHelp(context),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Text('De expresión regular a autómata mínimo',
                style: theme.headlineLarge),
            const SizedBox(height: 12),
            Text(
              'Convierte expresiones regulares y autómatas finitos en un AFD '
              'mínimo, con cada paso explicado.',
              style: theme.bodyLarge,
            ),
            const SizedBox(height: 24),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                      letterSpacing: 0.5,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Expresión regular',
                      hintText: '(a+b)*abb',
                      errorText: _error?.$1.mensaje,
                      errorMaxLines: 3,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  if (_error case (final error, final texto)
                      when error.posicion != null)
                    _ErrorPointer(texto: texto, posicion: error.posicion!),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (op, nombre) in const [
                        ('+', 'Unión'),
                        ('.', 'Concatenación'),
                        ('*', 'Estrella de Kleene'),
                        ('(', 'Abrir paréntesis'),
                        (')', 'Cerrar paréntesis'),
                      ])
                        Semantics(
                          label: nombre,
                          button: true,
                          excludeSemantics: true,
                          child: ActionChip(
                            label: Text(op,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                            onPressed: () => _insertar(op),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Convertir'),
                  ),
                ],
              ),
            ),
            if (_recientes.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Text('Recientes', style: theme.titleMedium)),
                  TextButton(
                    onPressed: _clearHistory,
                    child: const Text('Borrar'),
                  ),
                ],
              ),
              for (final r in _recientes.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.history_rounded,
                      color: AppColors.muted),
                  title: Text(r,
                      style: const TextStyle(
                          fontSize: 16, color: AppColors.ink)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      color: AppColors.muted),
                  onTap: () => _usar(r),
                ),
            ],
            const SizedBox(height: 36),
            Text('Herramientas', style: theme.titleLarge),
            const SizedBox(height: 14),
            _ToolTile(
              icon: Icons.account_tree_outlined,
              title: 'Convertir un autómata',
              subtitle: 'Define un AFN o AFN-ε y obtén su AFD mínimo.',
              onTap: _openBuilder,
            ),
            const SizedBox(height: 10),
            _ToolTile(
              icon: Icons.menu_book_outlined,
              title: 'Cómo escribir expresiones',
              subtitle: 'Operadores, precedencia y ejemplos.',
              onTap: () => showSyntaxHelp(context),
            ),
            const SizedBox(height: 36),
            Text('Ejemplos', style: theme.titleLarge),
            const SizedBox(height: 4),
            Text('Toca uno para convertirlo.', style: theme.bodyMedium),
            const SizedBox(height: 14),
            for (final ejemplo in ejemplosRegex) ...[
              SurfaceCard(
                onTap: () => _usar(ejemplo.expresion),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ejemplo.expresion,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(ejemplo.descripcion, style: theme.bodyMedium),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.muted),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet explaining the regex syntax the app accepts.
Future<void> showSyntaxHelp(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cómo escribir expresiones', style: theme.titleLarge),
              const SizedBox(height: 16),
              for (final (op, titulo, detalle) in const [
                ('+', 'Unión', 'a+b acepta "a" o "b".'),
                ('.', 'Concatenación', 'a.b acepta "ab". También puedes escribir ab.'),
                ('*', 'Estrella de Kleene', 'a* acepta cero o más "a", incluida la cadena vacía.'),
                ('( )', 'Agrupación', '(ab)* repite el bloque "ab".'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(op,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentDeep)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(titulo, style: theme.titleMedium),
                            const SizedBox(height: 2),
                            Text(detalle, style: theme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Text('Precedencia', style: theme.titleMedium),
              const SizedBox(height: 4),
              Text(
                '* se aplica primero, luego la concatenación y al final la '
                'unión: ab* significa a(b*), y a+bc significa a+(bc).',
                style: theme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text('Símbolos', style: theme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Usa letras o números como símbolos del alfabeto. Los '
                'espacios se ignoran.',
                style: theme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return SurfaceCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.accent, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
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
      color: AppColors.ink,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.5,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(text: texto.substring(0, posicion)),
            TextSpan(
              text: texto[posicion],
              style: const TextStyle(
                color: AppColors.error,
                backgroundColor: AppColors.errorSoft,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.error,
                decorationThickness: 2,
              ),
            ),
            TextSpan(text: texto.substring(posicion + 1)),
          ],
        ),
        semanticsLabel:
            'Error en el carácter ${posicion + 1}: ${texto[posicion]}',
      ),
    );
  }
}
