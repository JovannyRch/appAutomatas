import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Bottom sheet for picking which states a transition-table cell points to
/// (a cell can target more than one state, e.g. for a hand-built NFA).
/// Replaces the old inline `OpcionesEstados` dialog content. Returns the
/// selected states, or `null` if dismissed without saving.
Future<List<String>?> showStateOptionsSheet(
  BuildContext context, {
  required String fromState,
  required String letter,
  required List<String> estados,
  required List<String> initiallySelected,
}) {
  final selected = List<String>.from(initiallySelected);
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Semantics(
            namesRoute: true,
            label: 'Transición ($fromState, $letter)',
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
                  Text(
                    'Transición ($fromState, $letter)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8.0),
                  for (final q in estados)
                    SwitchListTile(
                      title: Text(q),
                      activeThumbColor: AppColors.orange,
                      value: selected.contains(q),
                      onChanged: (value) {
                        setSheetState(() {
                          if (value) {
                            selected.add(q);
                          } else {
                            selected.remove(q);
                          }
                        });
                      },
                    ),
                  const SizedBox(height: 8.0),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
                    onPressed: () => Navigator.pop(context, selected),
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
