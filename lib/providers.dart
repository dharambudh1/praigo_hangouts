// Purpose: Riverpod providers, HangoutsNotifier state actions, derived lists, and race guards.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';
import 'models.dart';
import 'rules.dart';

/// Current time provider (overridden in tests for fixed timestamps).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Asynchronous SharedPreferences loader (never blocks `main()`).
final prefsInitProvider = FutureProvider<SharedPreferences>((ref) => SharedPreferences.getInstance());

/// True once startup storage finished loading (or immediately in tests when overridden).
final appReadyProvider = Provider<bool>((ref) => !ref.watch(prefsInitProvider).isLoading);

/// Repository provider (swap with a backend repo later, or MemoryRepository in tests).
final repoProvider = Provider<HangoutRepository>((ref) {
  final prefs = ref.watch(prefsInitProvider).asData?.value;
  return prefs != null ? SharedPrefsRepository(prefs) : MemoryRepository();
});

/// Active student persona (no login required).
class StudentNotifier extends Notifier<Student> {
  @override
  Student build() {
    final id = ref.watch(repoProvider).loadStudentId();
    return CampusData.findStudent(id) ?? CampusData.students.first;
  }

  void switchTo(Student student) {
    state = student;
    ref.read(repoProvider).saveStudentId(student.id);
  }
}

final studentProvider = NotifierProvider<StudentNotifier, Student>(
  StudentNotifier.new,
);

/// Simple filter state for the campus feed.
class CategoryNotifier extends Notifier<HangoutCategory?> {
  @override
  HangoutCategory? build() => null;
  void toggle(HangoutCategory? cat) => state = state == cat ? null : cat;
  void clear() => state = null;
}

class SortNotifier extends Notifier<HangoutSort> {
  @override
  HangoutSort build() => HangoutSort.soonest;
  void toggle() => state =
      state == HangoutSort.soonest ? HangoutSort.fewestSpots : HangoutSort.soonest;
  void reset() => state = HangoutSort.soonest;
}

class SearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
  void clear() => state = '';
}

final categoryFilterProvider = NotifierProvider<CategoryNotifier, HangoutCategory?>(CategoryNotifier.new);
final sortProvider = NotifierProvider<SortNotifier, HangoutSort>(SortNotifier.new);
final searchProvider = NotifierProvider<SearchNotifier, String>(SearchNotifier.new);

/// Main hangout list controller — checks rules, guards against double-tap
/// race conditions, updates UI immediately, and persists locally.
class HangoutsNotifier extends Notifier<List<Hangout>> {
  int _counter = 0;
  final Set<String> _inFlight = {};

  @override
  List<Hangout> build() =>
      ref.watch(repoProvider).loadHangouts(ref.read(clockProvider)());

  JoinResult join(String hangoutId, {String? asStudentId}) {
    if (!_inFlight.add(hangoutId)) return const JoinError('Please wait — updating spots.');
    try {
      final result = HangoutRules.tryJoin(_find(hangoutId), asStudentId ?? ref.read(studentProvider).id, ref.read(clockProvider)());
      if (result is JoinSuccess) _replace(result.hangout);
      return result;
    } finally {
      _inFlight.remove(hangoutId);
    }
  }

  LeaveResult leave(String hangoutId) {
    if (!_inFlight.add(hangoutId)) return const LeaveError('Please wait — updating spots.');
    try {
      final result = HangoutRules.tryLeave(_find(hangoutId), ref.read(studentProvider).id);
      if (result is LeaveSuccess) _replace(result.hangout);
      return result;
    } finally {
      _inFlight.remove(hangoutId);
    }
  }

  SaveResult create({
    required String title, required String place, required DateTime startTime,
    required int maxPeople, required HangoutCategory category, String? note,
  }) {
    final now = ref.read(clockProvider)();
    _counter++;
    final result = HangoutRules.create(
      id: 'h-${now.microsecondsSinceEpoch}-$_counter', title: title, place: place,
      startTime: startTime, maxPeople: maxPeople, hostId: ref.read(studentProvider).id,
      category: category, now: now, note: note,
    );
    if (result is SaveSuccess) {
      state = List.unmodifiable([...state, result.hangout]);
      ref.read(repoProvider).saveHangouts(state);
    }
    return result;
  }

  SaveResult update({
    required String hangoutId, required String title, required String place,
    required DateTime startTime, required int maxPeople, required HangoutCategory category, String? note,
  }) {
    final result = HangoutRules.update(
      existing: _find(hangoutId), actorId: ref.read(studentProvider).id,
      title: title, place: place, startTime: startTime, maxPeople: maxPeople,
      category: category, now: ref.read(clockProvider)(), note: note,
    );
    if (result is SaveSuccess) _replace(result.hangout);
    return result;
  }

  SaveResult cancel(String hangoutId) {
    final result = HangoutRules.cancel(
      _find(hangoutId),
      ref.read(studentProvider).id,
    );
    if (result is SaveSuccess) _replace(result.hangout);
    return result;
  }

  Future<void> resetDemoData() async {
    state = List.unmodifiable(
      await ref.read(repoProvider).reset(ref.read(clockProvider)()),
    );
    ref.read(studentProvider.notifier).switchTo(CampusData.students.first);
    ref.read(categoryFilterProvider.notifier).clear();
    ref.read(searchProvider.notifier).clear();
    ref.read(sortProvider.notifier).reset();
  }

  Hangout? _find(String id) {
    for (final h in state) {
      if (h.id == id) return h;
    }
    return null;
  }

  void _replace(Hangout updated) {
    state = List.unmodifiable([
      for (final h in state) h.id == updated.id ? updated : h,
    ]);
    ref.read(repoProvider).saveHangouts(state);
  }
}

final hangoutsProvider = NotifierProvider<HangoutsNotifier, List<Hangout>>(
  HangoutsNotifier.new,
);

/// Derived feed list based on active window, category, search, and sort.
final feedProvider = Provider<List<Hangout>>((ref) {
  return HangoutRules.filterAndSort(
    hangouts: ref.watch(hangoutsProvider),
    now: ref.watch(clockProvider)(),
    category: ref.watch(categoryFilterProvider),
    query: ref.watch(searchProvider),
    sort: ref.watch(sortProvider),
  );
});

/// Active hangouts the current student joined (not hosting).
final myJoinedProvider = Provider<List<Hangout>>((ref) {
  final id = ref.watch(studentProvider).id;
  final now = ref.watch(clockProvider)();
  return ref
      .watch(hangoutsProvider)
      .where((h) => HangoutRules.isActive(h, now) && h.hasJoined(id) && !h.isHost(id))
      .toList()
    ..sort((a, b) => a.startTime.compareTo(b.startTime));
});

/// Active hangouts hosted by the current student.
final myHostedProvider = Provider<List<Hangout>>((ref) {
  final id = ref.watch(studentProvider).id;
  final now = ref.watch(clockProvider)();
  return ref
      .watch(hangoutsProvider)
      .where((h) => HangoutRules.isActive(h, now) && h.isHost(id))
      .toList()
    ..sort((a, b) => a.startTime.compareTo(b.startTime));
});
