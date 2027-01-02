// Purpose: Scrollable Sort & filter bottom sheet for the campus feed.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../providers.dart';
import 'chip_pill.dart';
import 'theme.dart';

/// Opens a scrollable bottom sheet to pick sort order and category filter.
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _FilterSheet(),
  );
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(sortProvider);
    final selectedCat = ref.watch(categoryFilterProvider);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Explicit iOS back button header.
            Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: 'Back',
                icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text),
              ),
              const Expanded(child: Text('Sort & filter', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text))),
              TextButton(
                onPressed: () {
                  ref.read(sortProvider.notifier).reset();
                  ref.read(categoryFilterProvider.notifier).clear();
                  ref.read(searchProvider.notifier).clear();
                },
                child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ]),
            const Divider(),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 12, 8, 6),
              child: Text('Sort by', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
            ),
            for (final option in HangoutSort.values)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                title: Text(option.label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
                subtitle: Text(
                  option == HangoutSort.soonest
                      ? 'Earliest starting hangouts first'
                      : 'Open hangouts with fewest spots first',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                trailing: sort == option
                    ? const HugeIcon(icon: HugeIcons.strokeRoundedCheckmarkCircle02, size: 20, color: AppColors.primary)
                    : null,
                onTap: () {
                  if (sort != option) ref.read(sortProvider.notifier).toggle();
                },
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(spacing: 8, runSpacing: 6, children: [
                ChipPill(
                  icon: HugeIcons.strokeRoundedGridView,
                  label: 'All',
                  active: selectedCat == null,
                  onTap: () => ref.read(categoryFilterProvider.notifier).clear(),
                ),
                for (final c in HangoutCategory.values)
                  ChipPill(
                    icon: c.icon,
                    label: c.shortLabel,
                    active: selectedCat == c,
                    onTap: () => ref.read(categoryFilterProvider.notifier).toggle(c),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: const Text('Done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
