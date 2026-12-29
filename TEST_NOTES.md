# Test Findings & Fixes

Real bugs discovered during automated widget & macOS integration testing (and resolved):

1. **Bottom-sheet vertical overflow (`student_sheet.dart`)**
   - *Symptom:* Caught by `test/app_widget_test.dart` — on shorter viewports (`600px`), the 6-student switcher sheet overflowed by `306px`.
   - *Fix:* Enabled `isScrollControlled: true` and wrapped the sheet body in `SingleChildScrollView`.

2. **Top-positioned `AlertInfo` overlay blocked top header taps (`alerts.dart`)**
   - *Symptom:* Caught by `integration_test/app_flow_test.dart` on macOS — right after joining a hangout, the `MessagePosition.top` alert banner overlapped the top-right avatar (`Switch student`) button and intercepted taps.
   - *Fix:* Defaulted `showAppAlert` to `MessagePosition.bottom` with `padding: 84.0` so alerts float cleanly above the bottom navigation bar without blocking header controls.

3. **Widget test off-screen tap (`feed_screen_test.dart`)**
   - *Symptom:* On the default `800×600` test surface, card #2's `Join` button sat slightly below the fold.
   - *Fix:* Added `await tester.ensureVisible(joinBtn)` before tapping.

4. **Android soft keyboard & `AlertInfo` timing (`emulator-5554`, API 37)**
   - *Symptom:* In `integration_test`, the 3s `AlertInfo` overlay overlapped bottom sheet submit buttons while rapid taps ran, and the open soft keyboard pushed `Post hangout` off-screen.
   - *Fix:* Lowered default `showAppAlert` duration to `2s` with `padding: 84.0` above the bottom navigation bar in `lib/ui/alerts.dart`, and dismissed the keyboard before tapping submit in `integration_test/app_flow_test.dart`.
   - *Verified:* Full flow passed on **Android 17 Emulator (`emulator-5554`)** in `31s`.
