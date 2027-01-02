// Purpose: Demo student persona switcher and week-1 sample data reset bottom sheet.
import 'package:alert_info/alert_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../providers.dart';
import 'alerts.dart';
import 'student_avatar.dart';
import 'theme.dart';

/// Opens the demo persona switcher sheet.
/// Lets reviewers test full-hangout guards across multiple students without login.
Future<void> showStudentSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _StudentSheet(),
  );
}

class _StudentSheet extends ConsumerWidget {
  const _StudentSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(studentProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Explicit back button for iOS.
            Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: 'Back',
                icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text),
              ),
              const Expanded(child: Text('Switch demo student', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text))),
            ]),
            const Padding(
              padding: EdgeInsets.only(left: 12, bottom: 10),
              child: Text('No login needed — switch personas to test full guards or host views.', style: TextStyle(fontSize: 13, color: AppColors.textSub)),
            ),
            for (final s in CampusData.students)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: StudentAvatar(student: s, radius: 19),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
                subtitle: Text(s.yearLabel, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                trailing: s.id == active.id ? const HugeIcon(icon: HugeIcons.strokeRoundedCheckmarkCircle02, size: 20, color: AppColors.success) : null,
                onTap: () {
                  ref.read(studentProvider.notifier).switchTo(s);
                  Navigator.of(context).maybePop();
                  showAppAlert(context, text: 'Viewing as ${s.name}');
                },
              ),
            const Divider(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(hangoutsProvider.notifier).resetDemoData();
                    if (!context.mounted) return;
                    Navigator.of(context).maybePop();
                    showAppAlert(context, text: 'Reset to week-1 demo data.', type: TypeInfo.success);
                  },
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedRefresh, size: 17, color: AppColors.textSub),
                  label: const Text('Reset week-1 demo data'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
