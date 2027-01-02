// Purpose: Repository interface, resilient SharedPreferences storage, in-memory test repo, and week-1 campus seed data.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Top-level helper run in a background isolate via [compute].
String _encodeHangoutsPayload(List<Map<String, dynamic>> items) => jsonEncode({
  'schemaVersion': 1, 'updatedAt': DateTime.now().toIso8601String(), 'items': items,
});

/// Storage contract so a real backend (Firestore/REST) can replace local storage
/// later without changing UI or state logic.
abstract interface class HangoutRepository {
  /// Loads all hangouts, falling back to week-1 seed data if empty/corrupt.
  List<Hangout> loadHangouts(DateTime now);

  /// Persists the full hangout list safely without crashing the UI.
  Future<void> saveHangouts(List<Hangout> hangouts);

  /// Loads the currently active student ID.
  String loadStudentId();

  /// Persists the currently active student ID.
  Future<void> saveStudentId(String studentId);

  /// Restores week-1 campus demo data and default student.
  Future<List<Hangout>> reset(DateTime now);
}

/// Resilient, versioned local DB backed by [SharedPreferences].
///
/// Safeguards:
/// - Writes a versioned JSON envelope (`schemaVersion` + `items`).
/// - Also reads legacy bare-list payloads cleanly.
/// - Skips malformed individual items instead of discarding valid data.
/// - Deduplicates duplicate IDs and validates capacity/title bounds.
/// - Catches read/write errors so storage failures never crash the app.
class SharedPrefsRepository implements HangoutRepository {
  /// Creates a local repository using the provided [SharedPreferences].
  SharedPrefsRepository(this._prefs);
  final SharedPreferences _prefs;

  static const String _hangoutsKey = 'praigo_hangouts_v1';
  static const String _studentKey = 'praigo_student_v1';

  @override
  List<Hangout> loadHangouts(DateTime now) {
    try {
      final raw = _prefs.getString(_hangoutsKey);
      if (raw == null || raw.isEmpty) return CampusData.seedHangouts(now);

      final decoded = jsonDecode(raw);
      // Support both versioned map envelope and legacy bare JSON list.
      final rawItems = switch (decoded) {
        {'items': final List<dynamic> items} => items,
        final List<dynamic> items => items,
        _ => null,
      };
      if (rawItems == null) return CampusData.seedHangouts(now);

      final seenIds = <String>{};
      final valid = <Hangout>[];
      for (final entry in rawItems) {
        if (entry is! Map<String, dynamic>) continue;
        final parsed = _tryParseValidHangout(entry);
        if (parsed != null && seenIds.add(parsed.id)) valid.add(parsed);
      }
      return valid.isEmpty ? CampusData.seedHangouts(now) : valid;
    } catch (_) {
      return CampusData.seedHangouts(now);
    }
  }

  /// Parses one JSON entry and verifies core invariants before accepting it.
  Hangout? _tryParseValidHangout(Map<String, dynamic> entry) {
    try {
      final h = Hangout.fromJson(entry);
      final isValid = h.id.isNotEmpty && h.title.isNotEmpty && h.place.isNotEmpty && h.maxPeople >= 2;
      return isValid ? h : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveHangouts(List<Hangout> hangouts) async {
    try {
      final rawItems = hangouts.map((h) => h.toJson()).toList(growable: false);
      // Offload JSON serialization to a background isolate for smooth 60/120fps.
      final payload = await compute(_encodeHangoutsPayload, rawItems);
      await _prefs.setString(_hangoutsKey, payload);
    } catch (_) {}
  }

  @override
  String loadStudentId() {
    try {
      final id = _prefs.getString(_studentKey);
      return (id != null && CampusData.findStudent(id) != null) ? id : CampusData.defaultStudentId;
    } catch (_) {
      return CampusData.defaultStudentId;
    }
  }

  @override
  Future<void> saveStudentId(String studentId) async {
    try { await _prefs.setString(_studentKey, studentId); } catch (_) {}
  }

  @override
  Future<List<Hangout>> reset(DateTime now) async {
    final seeded = CampusData.seedHangouts(now);
    await saveHangouts(seeded);
    await saveStudentId(CampusData.defaultStudentId);
    return seeded;
  }
}

/// Fast in-memory repository used in unit/widget tests and fallback mode.
class MemoryRepository implements HangoutRepository {
  /// Creates an in-memory store optionally preloaded with [initial] hangouts.
  MemoryRepository({List<Hangout>? initial}) : _hangouts = initial;
  List<Hangout>? _hangouts;
  String _studentId = CampusData.defaultStudentId;

  @override
  List<Hangout> loadHangouts(DateTime now) =>
      List.unmodifiable(_hangouts ?? CampusData.seedHangouts(now));

  @override
  Future<void> saveHangouts(List<Hangout> hangouts) async =>
      _hangouts = List.from(hangouts);

  @override
  String loadStudentId() => _studentId;

  @override
  Future<void> saveStudentId(String id) async => _studentId = id;

  @override
  Future<List<Hangout>> reset(DateTime now) async {
    final seeded = CampusData.seedHangouts(now);
    await saveHangouts(seeded);
    await saveStudentId(CampusData.defaultStudentId);
    return seeded;
  }
}

/// Week-1 North Campus seed snapshot. Times are always relative to [now].
abstract final class CampusData {
  static const String campusName = 'North Campus';
  static const String defaultStudentId = 'kabir';

  static const List<String> popularPlaces = [
    'Hostel C Tapri', 'Nescafe Hut', 'Central Library', 'Basketball Court', 'Main Lawn Gate',
  ];

  static const List<Student> students = [
    Student(id: 'kabir', name: 'Kabir Verma', yearLabel: '3rd yr · CS', colorValue: 0xFF1F6E5C, avatarAsset: 'assets/avatars/kabir.jpg'),
    Student(id: 'ananya', name: 'Ananya Rao', yearLabel: '2nd yr · Design', colorValue: 0xFFD95D39, avatarAsset: 'assets/avatars/ananya.jpg'),
    Student(id: 'rohan', name: 'Rohan Mehta', yearLabel: '3rd yr · ECE', colorValue: 0xFF33568D, avatarAsset: 'assets/avatars/rohan.jpg'),
    Student(id: 'meera', name: 'Meera Nair', yearLabel: '4th yr · Econ', colorValue: 0xFF8B5E34, avatarAsset: 'assets/avatars/meera.jpg'),
    Student(id: 'sid', name: 'Siddharth Joshi', yearLabel: '1st yr · ME', colorValue: 0xFF5E548E, avatarAsset: 'assets/avatars/sid.jpg'),
    Student(id: 'tanya', name: 'Tanya Kapoor', yearLabel: '2nd yr · CS', colorValue: 0xFF2B7A78, avatarAsset: 'assets/avatars/tanya.jpg'),
  ];

  /// Looks up a seeded student by ID, or returns `null`.
  static Student? findStudent(String id) {
    for (final s in students) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Resolves any attendee ID to a displayable [Student] (including guests).
  static Student resolveStudent(String id) =>
      findStudent(id) ??
      Student(id: id, name: 'Vikram S.', yearLabel: '4th yr · CE', colorValue: 0xFF7B6D63, avatarAsset: 'assets/avatars/vikram.jpg');

  /// Generates 11 realistic active hangouts spanning happening-now, 1-left, full, joined, and hosted.
  static List<Hangout> seedHangouts(DateTime now) {
    DateTime m(int mins) => now.add(Duration(minutes: mins));
    return [
      Hangout(id: 'h-dsa', title: 'Quick DSA sheet debug', place: 'Central Library, 2nd Fl', startTime: m(-10), maxPeople: 4, hostId: 'tanya', attendeeIds: const ['tanya', 'kabir'], category: HangoutCategory.study, note: 'Stuck on DP trees — near the windows.'),
      Hangout(id: 'h-chai', title: 'Chai & samosa break', place: 'Hostel C Tapri', startTime: m(18), maxPeople: 5, hostId: 'ananya', attendeeIds: const ['ananya', 'rohan', 'meera', 'sid'], category: HangoutCategory.chaiFood, note: 'Leaving from studio in 10 min!'),
      Hangout(id: 'h-bball', title: '3v3 half-court run', place: 'Old Basketball Court', startTime: m(35), maxPeople: 6, hostId: 'rohan', attendeeIds: const ['rohan', 'ananya', 'meera', 'sid', 'tanya', 'guest-1'], category: HangoutCategory.sports, note: 'Bring water. Winners stay on.'),
      Hangout(id: 'h-coffee', title: 'Post-lecture cold coffee', place: 'Nescafe Hut', startTime: m(55), maxPeople: 5, hostId: 'kabir', attendeeIds: const ['kabir', 'ananya', 'rohan'], category: HangoutCategory.chaiFood, note: 'Unwinding after Systems class.'),
      Hangout(id: 'h-walk', title: 'Evening walk to the lake', place: 'Main Lawn Gate', startTime: m(80), maxPeople: 6, hostId: 'meera', attendeeIds: const ['meera', 'sid'], category: HangoutCategory.walkChill, note: 'Easy pace, break from screens.'),
      Hangout(id: 'h-badminton', title: 'Badminton doubles', place: 'Indoor Court 2', startTime: m(105), maxPeople: 4, hostId: 'sid', attendeeIds: const ['sid', 'kabir', 'rohan'], category: HangoutCategory.sports, note: 'Have shuttles & one spare racket.'),
      Hangout(id: 'h-dbms', title: 'DBMS past-paper sprint', place: 'Reading Room B', startTime: m(130), maxPeople: 4, hostId: 'tanya', attendeeIds: const ['tanya', 'rohan', 'meera', 'ananya'], category: HangoutCategory.study, note: '2024 & 2025 normalization questions.'),
      Hangout(id: 'h-maggi', title: 'Maggi & snack run', place: 'Canteen Annex', startTime: m(170), maxPeople: 5, hostId: 'ananya', attendeeIds: const ['ananya'], category: HangoutCategory.chaiFood, note: 'Before the late rush starts.'),
      Hangout(id: 'h-frisbee', title: 'Sunset frisbee toss', place: 'Football Ground', startTime: m(210), maxPeople: 8, hostId: 'rohan', attendeeIds: const ['rohan', 'sid'], category: HangoutCategory.sports, note: 'Beginners totally welcome.'),
      Hangout(id: 'h-guitar', title: 'Guitar jam on the steps', place: 'Academic Block Steps', startTime: m(255), maxPeople: 6, hostId: 'meera', attendeeIds: const ['meera', 'ananya', 'tanya'], category: HangoutCategory.walkChill, note: 'Acoustic classics & indie Hindi.'),
      Hangout(id: 'h-os', title: 'OS revision before quiz', place: 'Hostel B Common Room', startTime: m(300), maxPeople: 5, hostId: 'tanya', attendeeIds: const ['tanya', 'sid'], category: HangoutCategory.study, note: 'Deadlocks and scheduling.'),
    ];
  }
}
