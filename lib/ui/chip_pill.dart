// Purpose: Custom unclipped filter/selection pill chip with HugeIcons support.
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Custom pill chip that never clips Google Fonts labels across frame loads.
class ChipPill extends StatelessWidget {
  const ChipPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final List<List<dynamic>>? icon;

  @override
  Widget build(BuildContext context) {
    final fg = active ? Colors.white : AppColors.text;
    return Material(
      color: active ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                HugeIcon(icon: icon!, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                softWrap: false,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
