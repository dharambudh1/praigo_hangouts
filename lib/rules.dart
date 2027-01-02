// Purpose: Pure business rules for join/leave guards, capacity checks, CRUD, filtering, and time formatting.
import 'models.dart';

/// Simple, pure business rules for hangouts (no Flutter, no storage).
/// Easy to read, unit-test, and later mirror on a backend.
abstract final class HangoutRules {
  static const Duration graceWindow = Duration(minutes: 20);
  static const Duration lookahead = Duration(hours: 6);
  static const int minPeople = 2;
  static const int maxPeople = 30;
  static const int maxTitle = 60;
  static const int maxPlace = 50;
  static const int maxNote = 140;

  /// True if a hangout is active in the "next few hours" feed window.
  static bool isActive(Hangout h, DateTime now) {
    if (h.isCancelled) return false;
    return !h.startTime.isBefore(now.subtract(graceWindow)) &&
        !h.startTime.isAfter(now.add(lookahead));
  }

  /// Adds [studentId] to [hangout] if active, not already joined, and not full.
  static JoinResult tryJoin(Hangout? hangout, String studentId, DateTime now) {
    if (hangout == null) return const JoinError('Hangout not found.');
    if (hangout.isCancelled) return const JoinError('Hangout was cancelled.');
    if (hangout.startTime.isBefore(now.subtract(graceWindow))) {
      return const JoinError('This hangout has already ended.');
    }
    if (hangout.hasJoined(studentId)) {
      return const JoinError("You've already joined.");
    }
    if (hangout.isFull) return const JoinError('This hangout is full.');

    return JoinSuccess(
      hangout.copyWith(attendeeIds: [...hangout.attendeeIds, studentId]),
    );
  }

  /// Removes [studentId] from [hangout]. Hosts must edit or cancel instead.
  static LeaveResult tryLeave(Hangout? hangout, String studentId) {
    if (hangout == null) return const LeaveError('Hangout not found.');
    if (hangout.isHost(studentId)) {
      return const LeaveError('Hosts can edit or cancel instead of leaving.');
    }
    if (!hangout.hasJoined(studentId)) {
      return const LeaveError("You haven't joined this hangout.");
    }

    return LeaveSuccess(
      hangout.copyWith(
        attendeeIds: hangout.attendeeIds.where((id) => id != studentId).toList(),
      ),
    );
  }

  /// Validates and creates a new hangout with the host auto-counted as #1.
  static SaveResult create({
    required String id, required String title, required String place,
    required DateTime startTime, required int maxPeople, required String hostId,
    required HangoutCategory category, required DateTime now, String? note,
  }) {
    final error = _validate(title, place, maxPeople, minPeople, note);
    if (error != null) return SaveError(error);
    if (!startTime.isAfter(now.subtract(const Duration(minutes: 1)))) {
      return const SaveError('Start time must be in the future.');
    }

    return SaveSuccess(
      Hangout(
        id: id,
        title: title.trim(),
        place: place.trim(),
        startTime: startTime,
        maxPeople: maxPeople,
        hostId: hostId,
        attendeeIds: [hostId],
        category: category,
        note: _cleanNote(note),
      ),
    );
  }

  /// Validates host edits; blocks shrinking capacity below current attendees.
  static SaveResult update({
    required Hangout? existing,
    required String actorId,
    required String title,
    required String place,
    required DateTime startTime,
    required int maxPeople,
    required HangoutCategory category,
    required DateTime now,
    String? note,
  }) {
    if (existing == null) return const SaveError('Hangout not found.');
    if (existing.isCancelled) return const SaveError('Already cancelled.');
    if (!existing.isHost(actorId)) {
      return const SaveError('Only the host can edit this hangout.');
    }
    if (maxPeople < existing.attendeeCount) {
      return SaveError(
        'Max people cannot be less than ${existing.attendeeCount} going.',
      );
    }

    final minAllowed = existing.attendeeCount < minPeople
        ? minPeople
        : existing.attendeeCount;
    final error = _validate(title, place, maxPeople, minAllowed, note);
    if (error != null) return SaveError(error);

    if (startTime != existing.startTime &&
        !startTime.isAfter(now.subtract(const Duration(minutes: 1)))) {
      return const SaveError('New start time must be in the future.');
    }

    final clean = _cleanNote(note);
    return SaveSuccess(
      existing.copyWith(
        title: title.trim(),
        place: place.trim(),
        startTime: startTime,
        maxPeople: maxPeople,
        category: category,
        note: clean,
        clearNote: clean == null,
      ),
    );
  }

  /// Marks a hangout cancelled when requested by its host.
  static SaveResult cancel(Hangout? existing, String actorId) {
    if (existing == null) return const SaveError('Hangout not found.');
    if (!existing.isHost(actorId)) {
      return const SaveError('Only the host can cancel this hangout.');
    }
    if (existing.isCancelled) return const SaveError('Already cancelled.');
    return SaveSuccess(existing.copyWith(isCancelled: true));
  }

  /// Filters active hangouts by category/search and sorts them.
  static List<Hangout> filterAndSort({
    required List<Hangout> hangouts,
    required DateTime now,
    HangoutCategory? category,
    String query = '',
    HangoutSort sort = HangoutSort.soonest,
  }) {
    final q = query.trim().toLowerCase();
    final list = hangouts.where((h) {
      if (!isActive(h, now)) return false;
      if (category != null && h.category != category) return false;
      if (q.isEmpty) return true;
      return h.title.toLowerCase().contains(q) ||
          h.place.toLowerCase().contains(q) ||
          (h.note?.toLowerCase().contains(q) ?? false);
    }).toList();

    list.sort((a, b) {
      if (sort == HangoutSort.fewestSpots) {
        if (a.isFull != b.isFull) return a.isFull ? 1 : -1;
        final bySpots = a.spotsLeft.compareTo(b.spotsLeft);
        if (bySpots != 0) return bySpots;
      }
      return a.startTime.compareTo(b.startTime);
    });
    return list;
  }

  /// Compact relative time label for cards (e.g. `In 18 min`, `In 1h 20m`).
  static String relativeTime(DateTime start, DateTime now) {
    final mins = start.difference(now).inMinutes;
    if (mins <= 0) return mins == 0 ? 'Starting now' : 'Started ${-mins}m ago';
    if (mins < 60) return 'In $mins min';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? 'In ${h}h' : 'In ${h}h ${m}m';
  }

  static String? _validate(String title, String place, int max, int min, String? note) {
    final t = title.trim();
    final p = place.trim();
    if (t.isEmpty) return 'Give your hangout a short title.';
    if (t.length > maxTitle) return 'Max $maxTitle characters.';
    if (p.isEmpty) return 'Add a spot on campus.';
    if (p.length > maxPlace) return 'Max $maxPlace characters.';
    if (max < min) return 'Need at least $min people.';
    if (max > maxPeople) return 'Max group size is $maxPeople.';
    final clean = _cleanNote(note);
    if (clean != null && clean.length > maxNote) return 'Max $maxNote chars.';
    return null;
  }

  static String? _cleanNote(String? note) {
    final trimmed = note?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
