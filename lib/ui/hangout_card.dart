// Purpose: Hangout card UI with SpotsPill, attendee avatar stack, and Join/Going/Full/Manage actions.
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
import 'detail_sheet.dart';
import 'student_avatar.dart';
import 'theme.dart';

/// Joins [hangout] for the active student and shows an AlertInfo banner.
void joinWithFeedback(BuildContext context, WidgetRef ref, Hangout hangout) {
  final result = ref.read(hangoutsProvider.notifier).join(hangout.id);
  switch (result) {
    case JoinSuccess():
      showAppAlert(context, text: "You're in for ${hangout.title}", type: TypeInfo.success);
    case JoinError(:final message):
      showAppAlert(context, text: message, type: TypeInfo.warning);
  }
}

/// Leaves [hangout] and shows an AlertInfo banner with a safe Undo action.
void leaveWithFeedback(BuildContext context, WidgetRef ref, Hangout hangout) {
  final studentId = ref.read(studentProvider).id;
  final result = ref.read(hangoutsProvider.notifier).leave(hangout.id);
  switch (result) {
    case LeaveSuccess():
      showAppAlert(
        context,
        text: 'Left ${hangout.title}',
        duration: 4,
        action: 'Undo',
        onAction: () {
          // Re-runs the full-hangout guard in case another student took the spot.
          final undo = ref.read(hangoutsProvider.notifier).join(hangout.id, asStudentId: studentId);
          if (undo is JoinError) {
            showAppAlert(context, text: undo.message, type: TypeInfo.warning);
          } else {
            showAppAlert(context, text: 'Rejoined ${hangout.title}', type: TypeInfo.success);
          }
        },
      );
    case LeaveError(:final message):
      showAppAlert(context, text: message, type: TypeInfo.error);
  }
}

/// Compact status pill: green = open, amber = 1–2 spots left, slate = full.
class SpotsPill extends StatelessWidget {
  const SpotsPill({super.key, required this.hangout});
  final Hangout hangout;

  @override
  Widget build(BuildContext context) {
    final left = hangout.spotsLeft;
    final urgent = !hangout.isFull && left <= 2;
    final label = hangout.isFull ? 'Full · ${hangout.attendeeCount}/${hangout.maxPeople}' : left == 1 ? '1 spot left' : '$left spots left';
    final bg = hangout.isFull ? AppColors.fullBg : (urgent ? AppColors.urgencySoft : AppColors.successSoft);
    final fg = hangout.isFull ? AppColors.fullText : (urgent ? AppColors.urgency : AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: urgent ? AppColors.gold : AppColors.border)),
      child: Text(label, style: ionioMono(size: 11, weight: FontWeight.w600, color: fg, letterSpacing: 0.1)),
    );
  }
}

/// Modular feed card surfacing title, place, time, spots left, and CTA.
class HangoutCard extends ConsumerWidget {
  const HangoutCard({super.key, required this.hangout});
  final Hangout hangout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final now = ref.watch(clockProvider)();
    final isHost = hangout.isHost(student.id);
    final isJoined = hangout.hasJoined(student.id);
    final host = CampusData.resolveStudent(hangout.hostId);
    final timeText = '${HangoutRules.relativeTime(hangout.startTime, now)} · ${DateFormat('h:mm a').format(hangout.startTime)}';
    final liveNow = !hangout.startTime.isAfter(now);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          showDetailSheet(context, hangout.id);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isJoined && !isHost ? AppColors.primary : AppColors.border,
              width: isJoined && !isHost ? 1.25 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Full-width Wrap pushes SpotsPill flush right while staying overflow-safe.
              SizedBox(width: double.infinity, child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: hangout.category.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)), child: Row(mainAxisSize: MainAxisSize.min, children: [HugeIcon(icon: hangout.category.icon, size: 13, color: hangout.category.fg), const SizedBox(width: 4), Text(hangout.category.shortLabel, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: hangout.category.fg))])),
                  if (isHost) Container(margin: const EdgeInsets.only(left: 6), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)), child: const Text('Hosting', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSub))),
                ]),
                SpotsPill(hangout: hangout),
              ])),
              const SizedBox(height: 10),
              Text(hangout.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: ionioHeading(size: 18)),
              const SizedBox(height: 6),
              // Place & time rows using HugeIcons
              Row(children: [
                const HugeIcon(icon: HugeIcons.strokeRoundedLocation01, size: 15, color: AppColors.textSub),
                const SizedBox(width: 5),
                Flexible(child: Text(hangout.place, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textSub))),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                HugeIcon(icon: HugeIcons.strokeRoundedClock01, size: 15, color: liveNow ? AppColors.urgency : AppColors.textSub),
                const SizedBox(width: 5),
                Flexible(child: Text(timeText, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: liveNow ? AppColors.urgency : AppColors.textSub, fontWeight: liveNow ? FontWeight.w600 : FontWeight.w500))),
              ]),
              const Padding(padding: EdgeInsets.symmetric(vertical: 11), child: Divider()),
              // Attendees + Host + Primary action button
              Row(children: [
                _MiniAvatars(ids: hangout.attendeeIds),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isHost ? '${hangout.attendeeCount}/${hangout.maxPeople} going' : 'by ${host.firstName}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                ),
                if (isHost)
                  OutlinedButton(onPressed: () => showDetailSheet(context, hangout.id), child: const Text('Manage'))
                else if (isJoined)
                  OutlinedButton.icon(
                    onPressed: () => leaveWithFeedback(context, ref, hangout),
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedTick02, size: 16, color: AppColors.success),
                    label: const Text('Going'),
                    style: OutlinedButton.styleFrom(backgroundColor: AppColors.successSoft, foregroundColor: AppColors.success),
                  )
                else
                  FilledButton(
                    onPressed: hangout.isFull ? null : () => joinWithFeedback(context, ref, hangout),
                    child: Text(hangout.isFull ? 'Full' : 'Join'),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Overlapping student avatar circles (shows up to 4 + overflow count).
class _MiniAvatars extends StatelessWidget {
  const _MiniAvatars({required this.ids});
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    final shown = ids.take(4).toList();
    final extra = ids.length - shown.length;
    final count = shown.length + (extra > 0 ? 1 : 0);
    return SizedBox(
      width: 28 + (count - 1) * 21.0, height: 28,
      child: Stack(children: [
        for (var i = 0; i < shown.length; i++)
          Positioned(left: i * 21.0, child: StudentAvatar(student: CampusData.resolveStudent(shown[i]), radius: 12, borderColor: Colors.white, borderWidth: 2)),
        if (extra > 0)
          Positioned(left: shown.length * 21.0, child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), child: CircleAvatar(radius: 12, backgroundColor: AppColors.muted, child: Text('+$extra', style: const TextStyle(fontSize: 9.5, color: AppColors.textSub, fontWeight: FontWeight.w700))))),
      ]),
    );
  }
}
