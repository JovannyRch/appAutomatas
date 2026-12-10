import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Replaces the `rflutter_alert` package's `Alert(type: success/error/warning)`
/// usages with a native [AlertDialog], so the dependency can be dropped and
/// the styling lives in one place instead of being repeated at every call site.
enum AppAlertType { info, success, error, warning }

Future<void> showAppAlert(
  BuildContext context, {
  required String title,
  required String message,
  AppAlertType type = AppAlertType.info,
}) {
  final IconData icon;
  final Color color;
  switch (type) {
    case AppAlertType.success:
      icon = Icons.check_circle_rounded;
      color = AppColors.success;
      break;
    case AppAlertType.error:
      icon = Icons.cancel_rounded;
      color = AppColors.error;
      break;
    case AppAlertType.warning:
      icon = Icons.warning_amber_rounded;
      color = Colors.amber;
      break;
    case AppAlertType.info:
      icon = Icons.info_outline_rounded;
      color = AppColors.accent;
      break;
  }

  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(icon, color: color, size: 40),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ),
      ],
    ),
  );
}
