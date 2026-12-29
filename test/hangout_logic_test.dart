import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praigo_hangouts/data.dart';
import 'package:praigo_hangouts/models.dart';
import 'package:praigo_hangouts/providers.dart';
import 'package:praigo_hangouts/rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 12, 29, 17);

  Hangout make({
    String id = 'h1',
    DateTime? start,
    int max = 3,
    String host = 'host',
    List<String> attendees = const ['host'],
    HangoutCategory category = HangoutCategory.chaiFood,
    String? note,
    bool cancelled = false,
  }) => Hangout(
    id: id, title: 'Chai break', place: 'Tapri',
    startTime: start ?? now.add(const Duration(minutes: 25)),
    maxPeople: max, hostId: host, attendeeIds: attendees,
    category: category, note: note, isCancelled: cancelled,
  );

  group('Models & Relative Time', () {
    test('covers Student initials, firstName, HangoutCategory.fromName, relativeTime', () {
      const solo = Student(id: 'x', name: 'Aadi', yearLabel: 'Alum', colorValue: 0);
      expect(solo.initials, 'A');
      expect(solo.firstName, 'Aadi');
      expect(CampusData.resolveStudent('unknown').name, 'Vikram S.');
      expect(HangoutCategory.fromName('missing'), HangoutCategory.chaiFood);
      expect(HangoutRules.relativeTime(now, now), 'Starting now');
      expect(HangoutRules.relativeTime(now.subtract(const Duration(minutes: 5)), now), 'Started 5m ago');
      expect(HangoutRules.relativeTime(now.add(const Duration(minutes: 20)), now), 'In 20 min');
      expect(HangoutRules.relativeTime(now.add(const Duration(hours: 2)), now), 'In 2h');
      expect(HangoutRules.relativeTime(now.add(const Duration(hours: 1, minutes: 20)), now), 'In 1h 20m');
    });
  });

  group('Join & Leave Rules', () {
    test('handles every join/leave success and error branch', () {
      expect(HangoutRules.tryJoin(null, 'kabir', now), isA<JoinError>());
      expect(HangoutRules.tryLeave(null, 'kabir'), isA<LeaveError>());

      final joined = HangoutRules.tryJoin(make(max: 2), 'kabir', now);
      final full = (joined as JoinSuccess).hangout;
      expect(full.isFull, isTrue);
      expect(full.spotsLeft, 0);
      expect(HangoutRules.tryJoin(full, 'tanya', now), isA<JoinError>());
      expect(HangoutRules.tryJoin(full, 'kabir', now), isA<JoinError>());
      expect(HangoutRules.tryJoin(make(cancelled: true), 'kabir', now), isA<JoinError>());
      expect(HangoutRules.tryJoin(make(start: now.subtract(const Duration(minutes: 25))), 'kabir', now), isA<JoinError>());
      expect(HangoutRules.tryJoin(make(start: now.subtract(const Duration(minutes: 10))), 'kabir', now), isA<JoinSuccess>());

      final left = (HangoutRules.tryLeave(full, 'kabir') as LeaveSuccess).hangout;
      expect(left.spotsLeft, 1);
      expect(HangoutRules.tryJoin(left, 'kabir', now), isA<JoinSuccess>());
      expect(HangoutRules.tryLeave(make(host: 'kabir', attendees: const ['kabir']), 'kabir'), isA<LeaveError>());
      expect(HangoutRules.tryLeave(make(), 'kabir'), isA<LeaveError>());
    });
  });

  group('Create, Update, Cancel & Filter', () {
    test('validates fields, capacity, authorization, and cancellation', () {
      final ok = HangoutRules.create(id: 'n1', title: ' Chai ', place: ' Tapri ', startTime: now.add(const Duration(minutes: 30)), maxPeople: 4, hostId: 'kabir', category: HangoutCategory.chaiFood, now: now, note: '  hi ');
      expect((ok as SaveSuccess).hangout.note, 'hi');
      expect(ok.hangout.spotsLeft, 3);
      expect(HangoutRules.create(id: 'e1', title: '', place: 'Tapri', startTime: now.add(const Duration(minutes: 10)), maxPeople: 3, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e2', title: 'A' * 61, place: 'Tapri', startTime: now.add(const Duration(minutes: 10)), maxPeople: 3, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e3', title: 'Ok', place: '', startTime: now.add(const Duration(minutes: 10)), maxPeople: 3, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e4', title: 'Ok', place: 'B' * 51, startTime: now.add(const Duration(minutes: 10)), maxPeople: 3, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e5', title: 'Ok', place: 'Tapri', startTime: now.add(const Duration(minutes: 10)), maxPeople: 1, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e6', title: 'Ok', place: 'Tapri', startTime: now.add(const Duration(minutes: 10)), maxPeople: 31, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());
      expect(HangoutRules.create(id: 'e7', title: 'Ok', place: 'Tapri', startTime: now.add(const Duration(minutes: 10)), maxPeople: 4, hostId: 'k', category: HangoutCategory.study, now: now, note: 'C' * 141), isA<SaveError>());
      expect(HangoutRules.create(id: 'e8', title: 'Ok', place: 'Tapri', startTime: now.subtract(const Duration(minutes: 5)), maxPeople: 4, hostId: 'k', category: HangoutCategory.study, now: now), isA<SaveError>());

      final h = make(host: 'ananya', attendees: const ['ananya', 'kabir', 'rohan']);
      expect(HangoutRules.update(existing: null, actorId: 'ananya', title: 'X', place: 'Y', startTime: h.startTime, maxPeople: 4, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      expect(HangoutRules.update(existing: h.copyWith(isCancelled: true), actorId: 'ananya', title: 'X', place: 'Y', startTime: h.startTime, maxPeople: 4, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      expect(HangoutRules.update(existing: h, actorId: 'kabir', title: 'X', place: 'Y', startTime: h.startTime, maxPeople: 4, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      expect(HangoutRules.update(existing: h, actorId: 'ananya', title: 'X', place: 'Y', startTime: h.startTime, maxPeople: 2, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      expect(HangoutRules.update(existing: h, actorId: 'ananya', title: '', place: 'Y', startTime: h.startTime, maxPeople: 4, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      expect(HangoutRules.update(existing: h, actorId: 'ananya', title: 'X', place: 'Y', startTime: now.subtract(const Duration(minutes: 5)), maxPeople: 4, category: HangoutCategory.chaiFood, now: now), isA<SaveError>());
      final upd = HangoutRules.update(existing: h, actorId: 'ananya', title: 'Updated', place: 'Nescafe', startTime: h.startTime, maxPeople: 5, category: HangoutCategory.study, now: now);
      expect((upd as SaveSuccess).hangout.title, 'Updated');

      expect(HangoutRules.cancel(null, 'ananya'), isA<SaveError>());
      expect(HangoutRules.cancel(h, 'kabir'), isA<SaveError>());
      expect(HangoutRules.cancel(h.copyWith(isCancelled: true), 'ananya'), isA<SaveError>());
      expect((HangoutRules.cancel(h, 'ananya') as SaveSuccess).hangout.isCancelled, isTrue);
    });

    test('filter and sort cover category, search note, and fewestSpots', () {
      final list = [
        make(id: 'full', max: 2, attendees: const ['a', 'b']),
        make(id: 'one', max: 2, attendees: const ['a'], note: 'quiet corner'),
        make(id: 'sport', category: HangoutCategory.sports),
        make(id: 'ended', start: now.subtract(const Duration(minutes: 30))),
        make(id: 'far', start: now.add(const Duration(hours: 8))),
      ];
      expect(HangoutRules.filterAndSort(hangouts: list, now: now, category: HangoutCategory.chaiFood, sort: HangoutSort.fewestSpots).map((h) => h.id), ['one', 'full']);
      expect(HangoutRules.filterAndSort(hangouts: list, now: now, query: 'corner').map((h) => h.id), ['one']);
    });
  });

  group('Resilient Local DB & Riverpod State', () {
    test('SharedPrefsRepository handles envelope, legacy list, dedupe, bad items, and corrupt JSON', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPrefsRepository(await SharedPreferences.getInstance());
      final seeded = repo.loadHangouts(now);
      await repo.saveHangouts([seeded.first.copyWith(title: 'Saved'), ...seeded.skip(1)]);
      expect(repo.loadHangouts(now).first.title, 'Saved');
      await repo.saveStudentId('tanya');
      expect(repo.loadStudentId(), 'tanya');
      await repo.reset(now);
      expect(repo.loadStudentId(), CampusData.defaultStudentId);

      // Legacy list with 1 valid, 1 duplicate ID, and 1 malformed item.
      final validJson = seeded.first.toJson();
      final legacy = jsonEncode([validJson, validJson, {'id': '', 'title': 'bad'}, 'not-a-map']);
      SharedPreferences.setMockInitialValues({'praigo_hangouts_v1': legacy});
      final legacyRepo = SharedPrefsRepository(await SharedPreferences.getInstance());
      expect(legacyRepo.loadHangouts(now).length, 1);

      SharedPreferences.setMockInitialValues({'praigo_hangouts_v1': '{broken'});
      final brokenRepo = SharedPrefsRepository(await SharedPreferences.getInstance());
      expect(brokenRepo.loadHangouts(now).length, seeded.length);
    });

    test('Riverpod providers support full CRUD, multi-user guard, filters, and reset', () async {
      final c = ProviderContainer(overrides: [clockProvider.overrideWithValue(() => now), repoProvider.overrideWithValue(MemoryRepository())]);
      addTearDown(c.dispose);

      expect(c.read(feedProvider), isNotEmpty);
      expect(c.read(myJoinedProvider), isNotEmpty);
      expect(c.read(myHostedProvider), isNotEmpty);

      c.read(categoryFilterProvider.notifier).toggle(HangoutCategory.sports);
      c.read(sortProvider.notifier).toggle();
      c.read(searchProvider.notifier).set('badminton');
      expect(c.read(feedProvider).length, 1);

      final created = (c.read(hangoutsProvider.notifier).create(title: 'New chai', place: 'Tapri', startTime: now.add(const Duration(minutes: 40)), maxPeople: 4, category: HangoutCategory.chaiFood) as SaveSuccess).hangout;
      expect(c.read(hangoutsProvider.notifier).update(hangoutId: created.id, title: 'Chai v2', place: 'Tapri', startTime: created.startTime, maxPeople: 4, category: HangoutCategory.chaiFood), isA<SaveSuccess>());
      expect(c.read(hangoutsProvider.notifier).cancel(created.id), isA<SaveSuccess>());

      expect(c.read(hangoutsProvider.notifier).join('h-chai'), isA<JoinSuccess>());
      expect(c.read(hangoutsProvider.notifier).leave('h-chai'), isA<LeaveSuccess>());
      c.read(studentProvider.notifier).switchTo(CampusData.findStudent('tanya')!);
      expect(c.read(hangoutsProvider.notifier).join('h-chai'), isA<JoinSuccess>());
      expect(c.read(hangoutsProvider.notifier).join('h-chai', asStudentId: 'kabir'), isA<JoinError>());

      await c.read(hangoutsProvider.notifier).resetDemoData();
      expect(c.read(studentProvider).id, CampusData.defaultStudentId);
      expect(c.read(categoryFilterProvider), isNull);
    });
  });
}
