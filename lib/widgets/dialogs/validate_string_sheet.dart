import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'confirm_dialog.dart';

/// The "Evaluar Cadena" flow: prompts for a string in a bottom sheet, runs
/// [validate] against it, and reports the result via [showAppAlert].
/// Extracted once from the two near-identical FAB `onPressed` blocks that
/// used to live in `automata_results.dart` and `er_results.dart`.
Future<void> showValidateStringSheet(
  BuildContext context, {
  required bool Function(String value) validate,
  required String subjectLabel,
}) async {
  final controller = TextEditingController();
  final result = await showModalBottomSheet<String>(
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
            top: 20,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Evaluar cadena', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  icon: Icon(Icons.spellcheck),
                  labelText: 'Escriba la cadena',
                ),
                onSubmitted: (value) => Navigator.pop(context, value),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
                onPressed: () => Navigator.pop(context, controller.text),
                child: const Text('Validar'),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (result == null || !context.mounted) return;

  final isValid = validate(result);
  if (!context.mounted) return;
  await showAppAlert(
    context,
    type: isValid ? AppAlertType.success : AppAlertType.error,
    title: isValid ? 'VÁLIDO' : 'INVÁLIDO',
    message: isValid
        ? "La cadena '$result' pertenece al $subjectLabel"
        : "La cadena '$result' no pertenece al $subjectLabel",
  );
}
