// Purpose: Hangout detail bottom sheet with attendee list, leave/undo, and host edit/cancel actions.
import 'package:alert_info/alert_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../models.dart';
import '../providers.dart';
import '../rules.dart';
import 'alerts.dart';
import 'hangout_card.dart';
import 'hangout_form_sheet.dart';
import 'student_avatar.dart';
import 'theme.dart';

/// Opens the detail sheet displaying hangout info, attendees, and actions.
Future<void> showDetailSheet(BuildContext context, String hangoutId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _DetailSheet(hangoutId: hangoutId),
  );
}

class _DetailSheet extends ConsumerWidget {
  const _DetailSheet({required this.hangoutId});
  final String hangoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch only this hangout via select() so unrelated edits skip rebuilding this sheet.
    final hangout = ref.watch(hangoutsProvider.select((list) => list.where((h) => h.id == hangoutId).firstOrNull));
    if (hangout == null || hangout.isCancelled) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text)),
            const Text('This hangout is no longer available.'),
          ]),
        ),
      );
    }

    final student = ref.watch(studentProvider);
    final now = ref.watch(clockProvider)();
    final isHost = hangout.isHost(student.id);
    final isJoined = hangout.hasJoined(student.id);
    final host = CampusData.resolveStudent(hangout.hostId);
    final timeText = '${HangoutRules.relativeTime(hangout.startTime, now)} · ${DateFormat('EEE, h:mm a').format(hangout.startTime)}';

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Explicit back button header for iOS.
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: 'Back',
                icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text),
              ),
              const Expanded(child: Text('Details', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text))),
              const SizedBox(width: 8),
              SpotsPill(hangout: hangout),
            ]),
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: hangout.category.bg, borderRadius: BorderRadius.circular(6)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      HugeIcon(icon: hangout.category.icon, size: 14, color: hangout.category.fg),
                      const SizedBox(width: 5),
                      Text(hangout.category.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: hangout.category.fg)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Text(hangout.title, style: ionioHeading(size: 24)),
                  const SizedBox(height: 10),
                  _Info(HugeIcons.strokeRoundedLocation01, hangout.place),
                  _Info(HugeIcons.strokeRoundedClock01, timeText),
                  _Info(HugeIcons.strokeRoundedUser, isHost ? 'Hosted by you' : 'Started by ${host.name} (${host.yearLabel})'),
                  if (hangout.note?.isNotEmpty ?? false)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                      child: Text(hangout.note!, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.text)),
                    ),
                  const SizedBox(height: 18),
                  Row(children: [
                    const HugeIcon(icon: HugeIcons.strokeRoundedUserGroup, size: 17, color: AppColors.text),
                    const SizedBox(width: 6),
                    Flexible(child: Text("Who's going (${hangout.attendeeCount}/${hangout.maxPeople})", overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text))),
                  ]),
                  const SizedBox(height: 6),
                  for (final id in hangout.attendeeIds) _AttendeeTile(id: id, isHost: id == hangout.hostId, isMe: id == student.id),
                ],
              ),
            ),
          ),
          // Sticky footer actions: host gets Cancel/Edit, others get Join/Leave.
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
            child: SafeArea(
              top: false,
              child: isHost
                  ? Row(children: [
                      Expanded(child: OutlinedButton.icon(onPressed: () => _confirmCancel(context, ref, hangout.id), icon: const HugeIcon(icon: HugeIcons.strokeRoundedDelete02, size: 17, color: AppColors.danger), style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(vertical: 14)), label: const Text('Cancel'))),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: FilledButton.icon(onPressed: () { Navigator.of(context).maybePop(); showHangoutFormSheet(context, existing: hangout); }, icon: const HugeIcon(icon: HugeIcons.strokeRoundedEdit02, size: 17, color: AppColors.primary), style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)), label: const Text('Edit hangout'))),
                    ])
                  : SizedBox(
                      width: double.infinity,
                      child: isJoined
                          ? OutlinedButton(onPressed: () { Navigator.of(context).maybePop(); leaveWithFeedback(context, ref, hangout); }, style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('Leave hangout'))
                          : FilledButton(onPressed: hangout.isFull ? null : () { Navigator.of(context).maybePop(); joinWithFeedback(context, ref, hangout); }, style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)), child: Text(hangout.isFull ? 'Hangout is full' : "I'm in · Join (${hangout.spotsLeft} left)")),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Prompts the host for confirmation before cancelling the hangout.
  Future<void> _confirmCancel(BuildContext context, WidgetRef ref, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Cancel this hangout?'),
        content: const Text("Everyone going will see it's no longer happening."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white, side: BorderSide.none), child: const Text('Cancel hangout')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final res = ref.read(hangoutsProvider.notifier).cancel(id);
    if (res is SaveSuccess && context.mounted) {
      Navigator.of(context).maybePop();
      showAppAlert(context, text: 'Hangout cancelled.');
    } else if (res is SaveError && context.mounted) {
      showAppAlert(context, text: res.message, type: TypeInfo.error);
    }
  }
}

/// Icon + text metadata row used inside the detail sheet.
class _Info extends StatelessWidget {
  const _Info(this.icon, this.label);
  final List<List<dynamic>> icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(children: [
      HugeIcon(icon: icon, size: 17, color: AppColors.textSub),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSub))),
    ]),
  );
}

/// One row representing a student attending the hangout.
class _AttendeeTile extends StatelessWidget {
  const _AttendeeTile({required this.id, required this.isHost, required this.isMe});
  final String id;
  final bool isHost;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final s = CampusData.resolveStudent(id);
    return ListTile(
      dense: true, contentPadding: EdgeInsets.zero,
      leading: StudentAvatar(student: s),
      title: Text(isMe ? '${s.name} (You)' : s.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(s.yearLabel, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      trailing: isHost ? const Text('Host', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSub)) : null,
    );
  }
}
