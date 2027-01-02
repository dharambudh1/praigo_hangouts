# PRAiGO — App Flow & Interview Cheat Sheet

A simple, end-to-end guide to how the **PRAiGO — Join a Hangout** Flutter + Riverpod app works.

---

## 1. Big Picture (How Everything Connects)

```mermaid
flowchart TD
    A["App Launch (main.dart)"] --> B["_AppGate (Splash Screen)"]
    B --> C["prefsInitProvider (SharedPreferences)"]
    C --> D["SharedPrefsRepository (Versioned JSON + compute)"]
    D --> E["HangoutsNotifier (providers.dart)"]

    E --> F["Derived Providers (feed, myJoined, myHosted)"]
    F --> G["HomeScreen (FloatingNavBar: Campus / My plans)"]
    G --> H["HangoutCard (Join / Going / Full / Manage)"]
    G --> I["FilterSheet (Sort & Category)"]
    G --> J["StudentSheet (Switch Persona / Reset)"]
    G --> K["HangoutFormSheet (Create / Edit)"]
    H --> L["DetailSheet (Attendees + Leave/Undo or Edit/Cancel)"]

    H -- "dispatch action" --> E
    K -- "dispatch action" --> E
    L -- "dispatch action" --> E
    E --> M["HangoutRules (Pure Dart + Sealed Results)"]
    M --> D
```

---

## 2. App Startup Flow
1. `main.dart` stays lightweight (no heavy blocking work before `runApp()`), sets a custom `ErrorWidget.builder`, wraps the app in outside-tap keyboard dismissal, and renders `_AppGate`.
2. `prefsInitProvider` initializes `SharedPreferences` asynchronously while the splash gate displays.
3. **Single Source of Truth**:
   - `SharedPrefsRepository` reads versioned JSON from local storage (with legacy bare-list support, per-item validation, duplicate-ID deduplication, and `try/catch` recovery back to `CampusData` week-1 seed data if storage is empty or corrupted).
   - `repoProvider` exposes the abstract `HangoutRepository` interface (`SharedPrefsRepository` in the app, `MemoryRepository` in unit/widget/integration tests).
4. Once `appReadyProvider` is ready, `HomeScreen` opens straight into **North Campus — Next few hours** with **zero login wall**.

---

## 3. Campus Feed, Search & Filter Flow
1. `feedProvider` derives the visible list from `hangoutsProvider`, `clockProvider`, `categoryFilterProvider`, `sortProvider`, and `searchProvider`.
2. **Time Window (`HangoutRules`)**:
   - Only shows hangouts happening in the next **6 hours**.
   - Keeps newly started hangouts visible for a **20-minute drop-in grace window** (e.g., *"Started 10m ago"*), since real students rarely arrive on the exact minute.
3. **Search & Filters**:
   - Direct search bar at the top matches titles and campus places.
   - Category pills (`All`, `Chai`, `Sports`, `Study`, `Chill`) use custom unclipped `ChipPill` widgets with `HugeIcons`.
   - **Sort & filter** bottom sheet switches between **Soonest** and **Fewest spots**.
4. **Empty States**: Distinct messages when a **filter/search** returns no matches vs. when the campus feed is genuinely empty.

---

## 4. Join & Leave Flow (Race-Safe)
1. **Join**:
   - Tapping **Join** on a card or in `DetailSheet` calls `HangoutsNotifier.join()`.
   - `HangoutRules.tryJoin()` returns a typed **sealed `JoinResult`** (success, full, already joined, etc.).
   - An **`_inFlight` race guard** prevents rapid double-taps from double-adding or conflicting.
   - Spot counts update immediately across **Campus**, **My plans**, and the floating nav badge.
2. **Full Guard**:
   - When `attendeeIds.length >= maxPeople`, the card shows **`Full · X/X`** and blocks any join attempt — even across different demo students.
3. **Leave + Undo**:
   - Leaving removes the current student from `attendeeIds` and shows an `alert_info` toast with **Undo** (`padding: 84.0` so it never blocks top actions).
   - Undo re-checks capacity safely before re-adding the student.

---

## 5. Create, Edit & Cancel Flow (Full CRUD)
1. **Create (`+` button)**:
   - Tapping the centered `+` button in `FloatingNavBar` opens `HangoutFormSheet`.
   - Quick campus spot chips, time presets (`+20m`, `+45m`, `+1h`, `+2h`) + native time picker, max-people stepper (**host auto-counted**), optional note, and inline validation.
   - Saves via `HangoutRules.create()` → persists via `compute()` isolate JSON encoding.
2. **Manage / Edit (`DetailSheet`)**:
   - Hosts see **`Cancel`** and **`Edit hangout`** inside `DetailSheet` (with an explicit iOS back chevron).
   - `Edit hangout` opens `HangoutFormSheet` pre-filled with existing values and saves via `HangoutRules.update()`.
3. **Cancel (Delete)**:
   - Tapping **`Cancel`** opens a confirmation `AlertDialog`.
   - Confirming removes the hangout via `HangoutRules.cancel()` from both **My plans** and **Campus**.

---

## 6. My Plans & Demo Student Switcher Flow
1. **My plans (`HomeScreen`)**:
   - Splits **`Joined`** and **`Hosting`** hangouts with live counts in both the segmented pills and the floating notched bottom nav bar.
   - `PopScope` ensures pressing Back on **My plans** returns cleanly to **Campus**.
2. **Switch Demo Student (`StudentSheet`)**:
   - Tapping the top-right avatar lets anyone switch across **6 seeded North Campus personas** (offline-bundled portraits) without logging in.
   - **Use case**: Fill the last spot as Kabir, switch to Tanya, and verify the full-hangout guard blocks her.
   - Includes one-tap **Reset week-1 demo data**.

---

## 7. Quick Interview Cheat Sheet (Key Engineering Choices)
| Topic | What We Did | Why It Matters |
| :--- | :--- | :--- |
| **State Management** | Beginner-friendly Riverpod (`Notifiers` + derived providers) | Simple, readable, testable, and zero `build_runner` / `get_it` boilerplate |
| **Backend Readiness** | Abstract `HangoutRepository` interface | Swap `SharedPrefsRepository` for Firestore/REST without touching UI or rules |
| **Pure Business Logic** | `HangoutRules` + sealed result classes (`JoinResult`, `LeaveResult`, `SaveResult`) | All guards, grace windows, and edge cases are pure Dart and easy to unit test |
| **Race & Crash Safety** | `_inFlight` guard + versioned JSON + `compute()` isolate + `try/catch` recovery | Blocks double-tap races, keeps UI thread smooth, and survives corrupted storage |
| **Real Student UX** | 20-min drop-in grace window, week-1 seed data, zero login wall, undo on leave | Opens straight into believable campus activity and forgives accidental taps |
| **Code Hygiene** | Strict `analysis_options.yaml`, every Dart file ≤ 200 lines | Easy for reviewers to read, maintain, and scale |
