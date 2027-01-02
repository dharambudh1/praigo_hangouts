// Purpose: Centralized alert_info toast helper with safe mounted checks and bottom positioning.
import 'package:alert_info/alert_info.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Shows a crisp top/bottom alert banner using `alert_info`.
/// Checks [BuildContext.mounted] so async callers never trigger overlay errors.
void showAppAlert(
  BuildContext context, {
  required String text,
  TypeInfo type = TypeInfo.info,
  MessagePosition position = MessagePosition.bottom,
  String? action,
  VoidCallback? onAction,
  int duration = 2,
}) {
  if (!context.mounted) return;
  AlertInfo.show(
    context: context,
    text: text,
    typeInfo: type,
    position: position,
    padding: position == MessagePosition.bottom ? 84.0 : 30.0,
    duration: duration,
    backgroundColor: AppColors.text,
    textColor: Colors.white,
    actionColor: const Color(0xFFD4D4D8),
    action: action,
    actionCallback: onAction,
  );
}
