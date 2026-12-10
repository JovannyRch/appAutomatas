import 'package:flutter/material.dart';

import 'confirm_dialog.dart';

/// The "Evaluar Cadena" flow: prompts for a string in a bottom sheet, then
/// either opens the animated simulation (when [onSimulate] is given) or
/// runs [validate] and reports the result via [showAppAlert].
/// Extracted once from the two near-identical FAB `onPressed` blocks that
/// used to live in `automata_results.dart` and `er_results.dart`.
Future<void> showValidateStringSheet(
  BuildContext context, {
  required bool Function(String value) validate,
  required String subjectLabel,
  void Function(String value)? onSimulate,
}) async {
  final controller = TextEditingController();
  final result = await showModalBottomSheet<(String, bool)>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return Semantics(
        namesRoute: true,
        label: 'Evaluar cadena',
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 0,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Evaluar cadena', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Deja el campo vacío para probar la cadena vacía (ε).',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Cadena',
                  hintText: 'abba',
                ),
                onSubmitted: (value) =>
                    Navigator.pop(context, (value, onSimulate != null)),
              ),
              const SizedBox(height: 12),
              if (onSimulate != null) ...[
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(context, (controller.text, true)),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Simular paso a paso'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, (controller.text, false)),
                  child: const Text('Solo validar'),
                ),
              ] else
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, (controller.text, false)),
                  child: const Text('Validar'),
                ),
            ],
          ),
        ),
      );
    },
  );

  if (result == null || !context.mounted) return;
  final (cadena, simular) = result;
  if (simular && onSimulate != null) {
    onSimulate(cadena);
    return;
  }

  final isValid = validate(cadena);
  if (!context.mounted) return;
  await showAppAlert(
    context,
    type: isValid ? AppAlertType.success : AppAlertType.error,
    title: isValid ? 'VÁLIDO' : 'INVÁLIDO',
    message: isValid
        ? "La cadena '$cadena' pertenece al $subjectLabel"
        : "La cadena '$cadena' no pertenece al $subjectLabel",
  );
}
