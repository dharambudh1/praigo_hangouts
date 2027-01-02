// Purpose: Create and edit hangout bottom sheet with quick spot/time chips, stepper, and validation.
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
import 'theme.dart';

/// Opens the bottom sheet to create a hangout or edit an existing one.
Future<void> showHangoutFormSheet(BuildContext context, {Hangout? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _HangoutFormSheet(existing: existing),
  );
}

class _HangoutFormSheet extends ConsumerStatefulWidget {
  const _HangoutFormSheet({this.existing});
  final Hangout? existing;

  @override
  ConsumerState<_HangoutFormSheet> createState() => _HangoutFormSheetState();
}

class _HangoutFormSheetState extends ConsumerState<_HangoutFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _place;
  late final TextEditingController _note;
  late HangoutCategory _category;
  late DateTime _startTime;
  late int _maxPeople;

  bool get _isEditing => widget.existing != null;
  int get _minAllowed => (widget.existing?.attendeeCount ?? HangoutRules.minPeople)
      .clamp(HangoutRules.minPeople, HangoutRules.maxPeople);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = ref.read(clockProvider)();
    _title = TextEditingController(text: e?.title ?? '');
    _place = TextEditingController(text: e?.place ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _category = e?.category ?? HangoutCategory.chaiFood;
    _startTime = e?.startTime ?? now.add(const Duration(minutes: 30));
    _maxPeople = e?.maxPeople ?? 4;
  }

  @override
  void dispose() { _title.dispose(); _place.dispose(); _note.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(clockProvider)();
    final openSpots = widget.existing != null ? (_maxPeople - widget.existing!.attendeeCount).clamp(0, _maxPeople) : _maxPeople - 1;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    // Pinned header + scrollable form + sticky SafeArea footer so "Post hangout"
    // is always reachable above the Android gesture bar / iOS home indicator.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
              child: Row(children: [
                IconButton(
                  onPressed: () { FocusManager.instance.primaryFocus?.unfocus(); Navigator.of(context).maybePop(); },
                  tooltip: 'Back',
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text),
                ),
                Expanded(child: Text(_isEditing ? 'Edit hangout' : 'Start a hangout', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text))),
              ]),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Title', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 6),
                  TextField(controller: _title, maxLength: HangoutRules.maxTitle, decoration: const InputDecoration(hintText: 'e.g. Chai at the tapri in 20', counterText: '')),
                  const SizedBox(height: 12),
                  const Text('Vibe', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final c in HangoutCategory.values)
                      ChoiceChip(
                        showCheckmark: false,
                        avatar: HugeIcon(icon: c.icon, size: 15, color: _category == c ? Colors.white : AppColors.text),
                        label: Text(c.shortLabel),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  const Text('Place on campus', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 6),
                  TextField(controller: _place, maxLength: HangoutRules.maxPlace, decoration: const InputDecoration(hintText: 'e.g. Nescafe Hut', prefixIcon: Padding(padding: EdgeInsets.all(12), child: HugeIcon(icon: HugeIcons.strokeRoundedLocation01, size: 18, color: AppColors.textSub)), counterText: '')),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final spot in CampusData.popularPlaces)
                      ActionChip(
                        avatar: const HugeIcon(icon: HugeIcons.strokeRoundedLocation01, size: 13, color: AppColors.textSub),
                        label: Text(spot, style: const TextStyle(fontSize: 11.5)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () { FocusManager.instance.primaryFocus?.unfocus(); setState(() => _place.text = spot); },
                      ),
                  ]),
                  const SizedBox(height: 12),
                  const Text('Start time', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final mins in const [20, 45, 60, 120])
                      ChoiceChip(
                        showCheckmark: false,
                        avatar: HugeIcon(icon: HugeIcons.strokeRoundedClock01, size: 14, color: (_startTime.difference(now).inMinutes - mins).abs() <= 2 ? Colors.white : AppColors.text),
                        label: Text(mins < 60 ? '+${mins}m' : '+${mins ~/ 60}h'),
                        selected: (_startTime.difference(now).inMinutes - mins).abs() <= 2,
                        onSelected: (_) => setState(() => _startTime = now.add(Duration(minutes: mins))),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _pickTime(context),
                      icon: const HugeIcon(icon: HugeIcons.strokeRoundedClock01, size: 16, color: AppColors.text),
                      label: Text(DateFormat('h:mm a').format(_startTime)),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Max people (including you)', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                      Text('$openSpots spots open for others', style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                    ])),
                    IconButton(onPressed: _maxPeople > _minAllowed ? () => setState(() => _maxPeople--) : null, icon: const HugeIcon(icon: HugeIcons.strokeRoundedMinusSign, size: 18, color: AppColors.text)),
                    Text('$_maxPeople', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    IconButton(onPressed: _maxPeople < HangoutRules.maxPeople ? () => setState(() => _maxPeople++) : null, icon: const HugeIcon(icon: HugeIcons.strokeRoundedPlusSign, size: 18, color: AppColors.text)),
                  ]),
                  const SizedBox(height: 12),
                  TextField(controller: _note, maxLength: HangoutRules.maxNote, decoration: const InputDecoration(hintText: 'Short note (optional)')),
                ]),
              ),
            ),
            // Sticky footer always stays visible above OS navigation bar.
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
              child: SafeArea(
                top: false,
                child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _submit, style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)), child: Text(_isEditing ? 'Save changes' : 'Post hangout'))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Opens the native time picker and rolls past times forward to tomorrow.
  Future<void> _pickTime(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = ref.read(clockProvider)();
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_startTime));
    if (picked == null || !mounted) return;
    var next = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    if (next.isBefore(now)) next = next.add(const Duration(days: 1));
    setState(() => _startTime = next);
  }

  /// Validates and saves create/edit changes, showing feedback via AlertInfo.
  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    final n = ref.read(hangoutsProvider.notifier);
    final res = _isEditing
        ? n.update(hangoutId: widget.existing!.id, title: _title.text, place: _place.text, startTime: _startTime, maxPeople: _maxPeople, category: _category, note: _note.text)
        : n.create(title: _title.text, place: _place.text, startTime: _startTime, maxPeople: _maxPeople, category: _category, note: _note.text);
    switch (res) {
      case SaveSuccess(:final hangout):
        Navigator.of(context).maybePop();
        showAppAlert(context, text: _isEditing ? 'Updated ${hangout.title}' : 'Posted ${hangout.title} · ${hangout.spotsLeft} left', type: TypeInfo.success);
      case SaveError(:final message):
        showAppAlert(context, text: message, type: TypeInfo.error);
    }
  }
}
