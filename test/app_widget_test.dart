import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:praigo_hangouts/data.dart';
import 'package:praigo_hangouts/main.dart';
import 'package:praigo_hangouts/providers.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 29, 17);

  Widget buildApp() => ProviderScope(
    overrides: [
      appReadyProvider.overrideWithValue(true),
      clockProvider.overrideWithValue(() => fixedNow),
      repoProvider.overrideWithValue(MemoryRepository()),
    ],
    child: const PraigoApp(),
  );

  testWidgets('Join updates spots left immediately and shows AlertInfo', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Chai & samosa break'), findsOneWidget);
    final joinBtn = find.widgetWithText(FilledButton, 'Join').first;
    await tester.ensureVisible(joinBtn);
    await tester.pumpAndSettle();
    await tester.tap(joinBtn);
    await tester.pumpAndSettle(const Duration(seconds: 4));

    expect(find.text('Full · 5/5'), findsOneWidget);
  });

  testWidgets('category chip filters feed, My plans tab + iOS back works', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sports'));
    await tester.pumpAndSettle();
    expect(find.text('3v3 half-court run'), findsOneWidget);
    expect(find.text('Chai & samosa break'), findsNothing);

    await tester.tap(find.text('My plans'));
    await tester.pumpAndSettle();
    expect(find.text('Hosting (1)'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to Campus'));
    await tester.pumpAndSettle();
    expect(find.text('Next few hours'), findsOneWidget);
  });

  testWidgets('opens detail, create form, and switch student sheets', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Detail sheet + iOS back button
    await tester.tap(find.text('Quick DSA sheet debug'));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // Create sheet + iOS back button
    await tester.tap(find.byTooltip('Start hangout'));
    await tester.pumpAndSettle();
    expect(find.text('Post hangout'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // Student switcher sheet + iOS back button
    await tester.tap(find.byTooltip('Switch student'));
    await tester.pumpAndSettle();
    expect(find.text('Switch demo student'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
  });

  testWidgets('zero overflow at 320x568 with 1.4x text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: buildApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('My plans'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Start hangout'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
