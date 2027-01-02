// Purpose: Main shell hosting the Campus feed tab, My plans tab, search bar, filters, and PopScope.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../models.dart';
import '../providers.dart';
import 'chip_pill.dart';
import 'filter_sheet.dart';
import 'floating_nav_bar.dart';
import 'hangout_card.dart';
import 'hangout_form_sheet.dart';
import 'student_avatar.dart';
import 'student_sheet.dart';
import 'theme.dart';

/// Main shell hosting the Campus feed and My plans tabs.
/// Uses [PopScope] so Back on "My plans" returns to "Campus".
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  void _goHomeTab() { FocusManager.instance.primaryFocus?.unfocus(); setState(() => _tab = 0); }

  @override
  Widget build(BuildContext context) {
    final int campusBadge = ref.watch(feedProvider.select((l) => l.length));
    final int myBadge = ref.watch(myJoinedProvider.select((l) => l.length)) +
        ref.watch(myHostedProvider.select((l) => l.length));

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != 0) _goHomeTab();
      },
      child: Scaffold(
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _tab, children: [_FeedTab(), _MyPlansTab(onBack: _goHomeTab)]),
        ),
        bottomNavigationBar: FloatingNavBar(
          selectedIndex: _tab,
          campusCount: campusBadge,
          myPlansCount: myBadge,
          onSelect: (i) { FocusManager.instance.primaryFocus?.unfocus(); setState(() => _tab = i); },
          onAddPressed: () { FocusManager.instance.primaryFocus?.unfocus(); showHangoutFormSheet(context); },
        ),
      ),
    );
  }
}

class _FeedTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends ConsumerState<_FeedTab> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final selectedCat = ref.watch(categoryFilterProvider);
    final query = ref.watch(searchProvider);
    final feed = ref.watch(feedProvider);
    final bottomPad = MediaQuery.paddingOf(context).bottom + 112;
    final hasFilter = selectedCat != null || query.trim().isNotEmpty;

    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(CampusData.campusName.toUpperCase(), style: ionioMono(size: 11, weight: FontWeight.w600, color: AppColors.gold, letterSpacing: 1.1)),
          Text('Next few hours', style: ionioHeading(size: 27)),
        ])),
        Tooltip(
          message: 'Switch student',
          child: InkWell(
            onTap: () { FocusManager.instance.primaryFocus?.unfocus(); showStudentSheet(context); },
            borderRadius: BorderRadius.circular(999),
            child: StudentAvatar(student: student, radius: 18, borderColor: AppColors.primary),
          ),
        ),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Row(children: [
        Expanded(child: TextField(
          controller: _searchCtrl, onChanged: (v) => ref.read(searchProvider.notifier).set(v),
          decoration: InputDecoration(
            hintText: 'Search chai, library, sports...', isDense: true,
            prefixIcon: const Padding(padding: EdgeInsets.all(12), child: HugeIcon(icon: HugeIcons.strokeRoundedSearch01, size: 18, color: AppColors.textSub)),
            suffixIcon: query.isEmpty ? null : IconButton(icon: const HugeIcon(icon: HugeIcons.strokeRoundedCancel01, size: 17, color: AppColors.textSub), onPressed: () { _searchCtrl.clear(); FocusManager.instance.primaryFocus?.unfocus(); ref.read(searchProvider.notifier).clear(); }),
          ),
        )),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Sort & filter',
          child: OutlinedButton(
            onPressed: () { FocusManager.instance.primaryFocus?.unfocus(); showFilterSheet(context); },
            style: OutlinedButton.styleFrom(backgroundColor: AppColors.surface, minimumSize: const Size(48, 48), padding: EdgeInsets.zero),
            child: const HugeIcon(icon: HugeIcons.strokeRoundedSorting05, size: 19, color: AppColors.text),
          ),
        ),
      ])),
      SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        ChipPill(icon: HugeIcons.strokeRoundedGridView, label: 'All', active: selectedCat == null, onTap: () => ref.read(categoryFilterProvider.notifier).clear()),
        const SizedBox(width: 8),
        for (final c in HangoutCategory.values) ...[
          ChipPill(icon: c.icon, label: c.shortLabel, active: selectedCat == c, onTap: () => ref.read(categoryFilterProvider.notifier).toggle(c)),
          const SizedBox(width: 8),
        ],
      ])),
      const SizedBox(height: 10),
      Expanded(
        child: feed.isEmpty
            ? SingleChildScrollView(padding: EdgeInsets.fromLTRB(32, 32, 32, bottomPad), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                HugeIcon(icon: hasFilter ? HugeIcons.strokeRoundedSearch01 : HugeIcons.strokeRoundedCalendar03, size: 32, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(hasFilter ? 'No matching hangouts' : 'Campus is quiet right now', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 6),
                Text(hasFilter ? 'Try clearing your search or switching category.' : 'Be the first to start chai, a game, or study session.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: AppColors.textSub)),
                const SizedBox(height: 14),
                if (hasFilter) OutlinedButton(onPressed: () { _searchCtrl.clear(); ref.read(searchProvider.notifier).clear(); ref.read(categoryFilterProvider.notifier).clear(); ref.read(sortProvider.notifier).reset(); }, child: const Text('Clear filters')) else FilledButton(onPressed: () => showHangoutFormSheet(context), child: const Text('Start a hangout')),
              ])))
            : ListView.separated(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad), itemCount: feed.length, separatorBuilder: (_, _) => const SizedBox(height: 12), itemBuilder: (_, i) => HangoutCard(hangout: feed[i])),
      ),
    ]);
  }
}

class _MyPlansTab extends ConsumerStatefulWidget {
  const _MyPlansTab({required this.onBack});
  final VoidCallback onBack;
  @override
  ConsumerState<_MyPlansTab> createState() => _MyPlansTabState();
}

class _MyPlansTabState extends ConsumerState<_MyPlansTab> {
  bool _showHosted = false;

  @override
  Widget build(BuildContext context) {
    final joined = ref.watch(myJoinedProvider);
    final hosted = ref.watch(myHostedProvider);
    final list = _showHosted ? hosted : joined;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 112;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(6, 10, 16, 8), child: Row(children: [
        IconButton(onPressed: widget.onBack, tooltip: 'Back to Campus', icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, size: 20, color: AppColors.text)),
        Expanded(child: Text('My plans', overflow: TextOverflow.ellipsis, style: ionioHeading(size: 27))),
      ])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, runSpacing: 6, children: [
        ChipPill(icon: HugeIcons.strokeRoundedTick02, label: 'Joined (${joined.length})', active: !_showHosted, onTap: () => setState(() => _showHosted = false)),
        ChipPill(icon: HugeIcons.strokeRoundedUser, label: 'Hosting (${hosted.length})', active: _showHosted, onTap: () => setState(() => _showHosted = true)),
      ])),
      const SizedBox(height: 10),
      Expanded(
        child: list.isEmpty
            ? SingleChildScrollView(padding: EdgeInsets.fromLTRB(32, 32, 32, bottomPad), child: Center(child: Text(_showHosted ? 'Not hosting anything yet.' : "Haven't joined any yet.", style: const TextStyle(color: AppColors.textSub))))
            : ListView.separated(padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad), itemCount: list.length, separatorBuilder: (_, _) => const SizedBox(height: 12), itemBuilder: (_, i) => HangoutCard(hangout: list[i])),
      ),
    ]);
  }
}
