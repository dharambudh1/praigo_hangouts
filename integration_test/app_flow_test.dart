import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:praigo_hangouts/data.dart';
import 'package:praigo_hangouts/main.dart';
import 'package:praigo_hangouts/providers.dart';

/// End-to-end automation test covering the core student journey.
/// Run on any connected Android or iOS device/emulator with:
/// `flutter test integration_test/app_flow_test.dart`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final fixedNow = DateTime(2026, 12, 29, 17);

  Widget buildApp() => ProviderScope(
    overrides: [
      appReadyProvider.overrideWithValue(true),
      clockProvider.overrideWithValue(() => fixedNow),
      repoProvider.overrideWithValue(MemoryRepository()),
    ],
    child: const PraigoApp(),
  );

  testWidgets('full flow: join, full guard across users, create, edit, cancel, reset', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // 1. Lands directly on North Campus feed.
    expect(find.text('Next few hours'), findsOneWidget);
    expect(find.text('Chai & samosa break'), findsOneWidget);

    // 2. Join last open spot on Chai & samosa break (4/5 -> 5/5 Full).
    final joinBtn = find.widgetWithText(FilledButton, 'Join').first;
    await tester.ensureVisible(joinBtn);
    await tester.pumpAndSettle();
    await tester.tap(joinBtn);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('Full · 5/5'), findsOneWidget);

    // 3. Switch demo student to Tanya Kapoor; Chai must remain Full.
    await tester.tap(find.byTooltip('Switch student'));
    await tester.pumpAndSettle();
    final tanyaTile = find.text('Tanya Kapoor');
    await tester.ensureVisible(tanyaTile);
    await tester.pumpAndSettle();
    await tester.tap(tanyaTile);
    await tester.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.text('Full · 5/5'), findsOneWidget);

    // 4. Create a new hangout with host auto-counted (max 4 -> 3 spots left).
    await tester.tap(find.byTooltip('Start hangout'));
    await tester.pumpAndSettle();
    final sheetFields = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(sheetFields.first, 'Integration Chai');
    await tester.enterText(sheetFields.at(1), 'Nescafe Hut');
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final postBtn = find.widgetWithText(FilledButton, 'Post hangout');
    await tester.tap(postBtn);
    await tester.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    // 5. Open My plans -> Hosting -> verify created hangout -> Edit title.
    await tester.tap(find.text('My plans'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Hosting ('));
    await tester.pumpAndSettle();
    expect(find.text('Integration Chai'), findsOneWidget);
    expect(find.text('3 spots left'), findsWidgets);

    await tester.tap(find.text('Integration Chai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit hangout'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)).first,
      'Updated Integration Chai',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final saveBtn = find.widgetWithText(FilledButton, 'Save changes');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.text('Updated Integration Chai'), findsWidgets);

    // 6. Detail sheet is still open OR updated in place — cancel the hangout.
    if (find.widgetWithText(OutlinedButton, 'Cancel').evaluate().isEmpty) {
      await tester.tap(find.text('Updated Integration Chai').first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel hangout'));
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('Updated Integration Chai'), findsNothing);

    // 7. Return to Campus via iOS back button and reset demo data.
    await tester.tap(find.byTooltip('Back to Campus'));
    await tester.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset week-1 demo data'));
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('Chai & samosa break'), findsOneWidget);
    expect(find.text('1 spot left'), findsWidgets);
  });
}
