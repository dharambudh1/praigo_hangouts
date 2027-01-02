// Purpose: Immutable data models (Student, Hangout, enums) and sealed action result types.
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

/// Categories used for fast scanning and filtering on the campus feed.
enum HangoutCategory {
  chaiFood('Chai & Food', 'Chai', HugeIcons.strokeRoundedCoffee01, Color(0xFF17160F), Color(0xFFF4F4F5)),
  sports('Sports', 'Sports', HugeIcons.strokeRoundedBasketball01, Color(0xFF17160F), Color(0xFFF4F4F5)),
  study('Study', 'Study', HugeIcons.strokeRoundedBookOpen01, Color(0xFF17160F), Color(0xFFF4F4F5)),
  walkChill('Walk & Chill', 'Chill', HugeIcons.strokeRoundedTree02, Color(0xFF17160F), Color(0xFFF4F4F5));

  /// Creates a category with display labels, a HugeIcon, and soft chip colors.
  const HangoutCategory(this.label, this.shortLabel, this.icon, this.fg, this.bg);

  final String label;
  final String shortLabel;
  final List<List<dynamic>> icon;
  final Color fg;
  final Color bg;

  /// Parses a stored category name safely, defaulting to [chaiFood] if unknown.
  static HangoutCategory fromName(String? value) =>
      values.firstWhere((c) => c.name == value, orElse: () => chaiFood);
}

/// Sort options offered in the campus feed header.
enum HangoutSort {
  soonest('Soonest'),
  fewestSpots('Fewest spots');

  /// Creates a sort option with a human-readable label.
  const HangoutSort(this.label);
  final String label;
}

/// Represents a student persona on the campus.
@immutable
class Student {
  /// Creates an immutable student record.
  const Student({
    required this.id,
    required this.name,
    required this.yearLabel,
    required this.colorValue,
    this.avatarAsset,
  });

  final String id;
  final String name;
  final String yearLabel;
  final int colorValue;
  final String? avatarAsset;

  /// Returns the student's first name for compact attribution labels.
  String get firstName => name.split(' ').first;

  /// Returns 1–2 uppercase initials for avatar circles.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// Immutable hangout domain model with derived capacity getters and JSON helpers.
@immutable
class Hangout {
  /// Creates a hangout with an unmodifiable copy of [attendeeIds].
  Hangout({
    required this.id,
    required this.title,
    required this.place,
    required this.startTime,
    required this.maxPeople,
    required this.hostId,
    required List<String> attendeeIds,
    required this.category,
    this.note,
    this.isCancelled = false,
  }) : attendeeIds = List.unmodifiable(attendeeIds);

  final String id;
  final String title;
  final String place;
  final DateTime startTime;
  final int maxPeople;
  final String hostId;
  final List<String> attendeeIds;
  final HangoutCategory category;
  final String? note;
  final bool isCancelled;

  /// Number of students currently attending (including the host).
  int get attendeeCount => attendeeIds.length;

  /// Remaining open spots, clamped so it never goes negative.
  int get spotsLeft => (maxPeople - attendeeIds.length).clamp(0, maxPeople);

  /// Whether capacity has been reached and nobody else can join.
  bool get isFull => attendeeIds.length >= maxPeople;

  /// Whether [studentId] created/hosts this hangout.
  bool isHost(String studentId) => hostId == studentId;

  /// Whether [studentId] is already in the attendee list.
  bool hasJoined(String studentId) => attendeeIds.contains(studentId);

  /// Returns a modified copy of this hangout while keeping it immutable.
  Hangout copyWith({
    String? title,
    String? place,
    DateTime? startTime,
    int? maxPeople,
    List<String>? attendeeIds,
    HangoutCategory? category,
    String? note,
    bool clearNote = false,
    bool? isCancelled,
  }) => Hangout(
    id: id,
    title: title ?? this.title,
    place: place ?? this.place,
    startTime: startTime ?? this.startTime,
    maxPeople: maxPeople ?? this.maxPeople,
    hostId: hostId,
    attendeeIds: attendeeIds ?? this.attendeeIds,
    category: category ?? this.category,
    note: clearNote ? null : (note ?? this.note),
    isCancelled: isCancelled ?? this.isCancelled,
  );

  /// Serializes this hangout into a JSON-compatible map for local storage.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'place': place,
    'startTime': startTime.toIso8601String(),
    'maxPeople': maxPeople,
    'hostId': hostId,
    'attendeeIds': attendeeIds,
    'category': category.name,
    'note': note,
    'isCancelled': isCancelled,
  };

  /// Parses a hangout from stored JSON, validating required fields.
  factory Hangout.fromJson(Map<String, dynamic> json) {
    final attendees = ((json['attendeeIds'] as List<dynamic>?) ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    return Hangout(
      id: (json['id'] as String).trim(),
      title: (json['title'] as String).trim(),
      place: (json['place'] as String).trim(),
      startTime: DateTime.parse(json['startTime'] as String),
      maxPeople: (json['maxPeople'] as num).toInt(),
      hostId: (json['hostId'] as String).trim(),
      attendeeIds: attendees,
      category: HangoutCategory.fromName(json['category'] as String?),
      note: json['note'] as String?,
      isCancelled: (json['isCancelled'] as bool?) ?? false,
    );
  }
}

/// Sealed result returned when attempting to join a hangout.
sealed class JoinResult { const JoinResult(); }
final class JoinSuccess extends JoinResult { const JoinSuccess(this.hangout); final Hangout hangout; }
final class JoinError extends JoinResult { const JoinError(this.message); final String message; }

/// Sealed result returned when attempting to leave a hangout.
sealed class LeaveResult { const LeaveResult(); }
final class LeaveSuccess extends LeaveResult { const LeaveSuccess(this.hangout); final Hangout hangout; }
final class LeaveError extends LeaveResult { const LeaveError(this.message); final String message; }

/// Sealed result returned when creating, editing, or cancelling a hangout.
sealed class SaveResult { const SaveResult(); }
final class SaveSuccess extends SaveResult { const SaveSuccess(this.hangout); final Hangout hangout; }
final class SaveError extends SaveResult { const SaveError(this.message); final String message; }
