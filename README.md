# PRAiGO — Join a Hangout

> Spontaneous campus hangouts happening in the next few hours — chai breaks, pickup games, study sprints, and evening walks.

<p align="center">
  <img src="assets/app_icon.png" alt="PRAiGO App Icon" width="88" />
</p>

---

## 1. Purpose & Impact

College plans usually die in messy WhatsApp groups — buried messages, awkward headcounts, and "anyone free?" texts nobody answers in time.

**PRAiGO** turns spontaneous hangouts into a single, scannable live feed for one campus (**North Campus**). It opens straight into week-1 campus activity with **no login wall**, **no backend setup**, and **instant offline-first persistence**:

- Students spot what is happening *right now* or in the next 6 hours (with title, place, start time, and exact spots left).
- Starting a hangout takes seconds using quick spot chips, time presets, and a simple headcount stepper.
- Joining and leaving updates spot counts immediately, enforces full-hangout and duplicate-join guards, and survives app restarts.

*(See the [Product Note](#3-product-note-1-page-max) section below for product decisions and next steps.)*

---

## 2. Demo Video & Screenshots (Android + iOS)

### Demo Video
[![PRAiGO Demo Preview](docs/demo_preview.gif)](docs/demo_video.mp4)

*[Click to watch/download the full HD `demo_video.mp4`](docs/demo_video.mp4) (1m 11s, 1.4 MB)*

### Screenshots
Captured directly from **Android Emulator (API 37)** and **iOS Simulator (iPhone 18 Pro, iOS 27.3)**.

#### Android
| 1. Campus | 2. My plans | 3. Start a hangout | 4. Manage a hangout | 5. Switch student |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/android/01_campus.png" width="175" alt="Android Campus feed" /> | <img src="docs/screenshots/android/02_my_plans.png" width="175" alt="Android My plans" /> | <img src="docs/screenshots/android/03_start_hangout.png" width="175" alt="Android Start a hangout" /> | <img src="docs/screenshots/android/04_manage_hangout.png" width="175" alt="Android Manage a hangout" /> | <img src="docs/screenshots/android/05_switch_student.png" width="175" alt="Android Switch student" /> |

#### iOS
| 1. Campus | 2. My plans | 3. Start a hangout | 4. Manage a hangout | 5. Switch student |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/ios/01_campus.png" width="175" alt="iOS Campus feed" /> | <img src="docs/screenshots/ios/02_my_plans.png" width="175" alt="iOS My plans" /> | <img src="docs/screenshots/ios/03_start_hangout.png" width="175" alt="iOS Start a hangout" /> | <img src="docs/screenshots/ios/04_manage_hangout.png" width="175" alt="iOS Manage a hangout" /> | <img src="docs/screenshots/ios/05_switch_student.png" width="175" alt="iOS Switch student" /> |

---

## 3. Product Note (1 Page Max)

### Who did you build this for?
I built this for college students right after a long class ends, after finishing their day, or while staying at the hostel with some free time. Maybe they want to grab chai and snacks at the canteen, go to the library to study, play a quick game, or just chill. Usually they message a WhatsApp group, and it gets buried under memes and class notes because WhatsApp is not made just for campus hangouts. PRAiGO is built only for this. You open one screen and immediately see who is actually stepping out right now.

### One thing you decided that the brief didn't tell you (and the option you turned down)
I kept hangouts visible for 20 minutes after their start time, with a small label like "Started 10m ago". If someone posts chai at 4:00 PM and another student opens the app at 4:05 PM, the group is probably still there. Hiding it at 4:00 PM sharp did not feel realistic for campus life. The option I turned down was treating hangouts like calendar events that disappear the exact minute they start.

### What you'd build next (and the number that would tell you it worked)
Next, I would connect a real backend and add simple phone notifications so students know when a new hangout pops up nearby. The number I would watch is how many posted hangouts get at least one other student to join before the start time.

### What you left out on purpose
I left out login/Firebase, full chat, and maps on purpose. Opening straight into a working week 1 feed lets anyone test the app right away without any setup. I skipped chat so it stays about quick meetups and does not turn into another noisy WhatsApp group. Maps and payments can wait until students actually use the core app on one campus.

---

## 4. How to Get Started

> **Quick try (Android):** [Download universal release APK (`PRAiGO-v1.0.0.apk`)](https://github.com/dharambudh1/praigo_hangouts/releases/tag/v1.0.0)

### Prerequisites
- Flutter 3.x (verified with **Flutter 3.50.0 / Dart 3.14.0**)
- Supported platforms: **Android** and **iOS**

### Install & run
```bash
flutter pub get
flutter run
```

### Run static analysis & tests
```bash
flutter analyze
flutter test
```

### Run integration flow test
```bash
flutter test integration_test/app_flow_test.dart
```

> **Tip for testing multi-user guards:** Tap the avatar in the top-right corner of **Campus** to **Switch demo student** (for example, fill the last spot as Kabir, switch to Tanya, and verify the full-hangout guard blocks joining) or **Reset week-1 demo data**.

---

## 5. Features

- **Live Campus Feed (`Next few hours`)**: Scannable cards with category pill, title, place, relative + clock start time, urgency-highlighted spots left, host attribution, and outlined attendee portrait stack.
- **Create, Edit & Cancel Hangouts**: Scrollable bottom sheet with quick campus spot chips, time presets (`+20m`, `+45m`, `+1h`, `+2h`) + native time picker, max-people stepper (host auto-counted), optional note, and inline validation.
- **Join & Leave with Guards**: Instant Riverpod state updates, hard full-hangout guard, duplicate-join protection, double-tap race guard, attendee list bottom sheet, and **Undo** toast on leave (safely re-checks capacity).
- **My Plans**: Dedicated tab splitting **Joined** and **Hosting** hangouts with a live count badge on the floating notched bottom navigation bar.
- **Search, Filter & Sort**: Direct search bar at the top, category chips (`All`, `Chai`, `Sports`, `Study`, `Chill`) with `HugeIcons`, **Sort & filter** bottom sheet (`Soonest` / `Fewest spots`), and distinct empty states for filtered vs. empty campus feeds.
- **Demo Persona Switcher & Reset**: Instant persona switching across 6 seeded students (with offline-bundled portraits) and one-tap week-1 demo data reset.
- **Offline-First Resilience**: Versioned JSON persistence via `shared_preferences` with per-item validation, duplicate-ID deduplication, background `compute()` JSON encoding, and safe recovery if storage is empty or corrupted.
- **UX Polish**: Floating rounded notched bottom nav bar, centered `+` action button, explicit iOS back chevrons, outside-tap keyboard dismissal, OS safe-area handling, and `alert_info` toast feedback.

---

## 6. Architecture

Built with clean separation and **beginner-friendly Riverpod** — no `get_it`, no `build_runner`, no Firebase setup friction, and every Dart file kept under 200 lines.

```mermaid
flowchart TD
    UI["UI Layer (Screens & Bottom Sheets)"]
    UI -- "watch derived state" --> DP["Derived Providers (feed, myJoined, myHosted)"]
    UI -- "dispatch actions" --> HN["HangoutsNotifier (join, leave, create, update, cancel, reset)"]
    DP --> CL["clockProvider / filter / sort / search / student"]
    HN --> HR["HangoutRules (pure Dart + sealed results)"]
    HN --> REPO["HangoutRepository (abstract interface)"]
    REPO --> SP["SharedPrefsRepository (versioned JSON + isolate compute)"]
    REPO --> MEM["MemoryRepository (unit & widget tests)"]
```

### Key Design Choices
- **Swappable Repository Interface (`HangoutRepository`)**: The app uses `SharedPrefsRepository` today and tests use `MemoryRepository`, so plugging in a real backend (Firestore/REST/Supabase) only requires implementing the interface.
- **Pure Business Rules (`HangoutRules`)**: Join/leave guards, capacity checks, 20-minute drop-in grace window, 6-hour feed lookahead, filtering, and sorting live in pure Dart with sealed result types (`JoinResult`, `LeaveResult`, `SaveResult`).
- **Non-Blocking Startup**: `main()` stays lightweight; `prefsInitProvider` initializes storage while a splash gate renders cleanly.

### Folder Structure
```text
lib/
├── main.dart                  # Lightweight startup, ErrorWidget, keyboard dismiss, splash gate
├── models.dart                # Student, Hangout, HangoutCategory, HangoutSort, sealed results
├── rules.dart                 # Pure rules (join, leave, create, update, cancel, filter, sort)
├── data.dart                  # HangoutRepository, SharedPrefsRepository, MemoryRepository, seed data
├── providers.dart             # Riverpod providers, HangoutsNotifier, race guard
└── ui/
    ├── theme.dart             # Light neutral editorial palette, Playfair Display / Inter / JetBrains Mono
    ├── alerts.dart            # Centralized alert_info toast helper
    ├── chip_pill.dart         # Unclipped pill chip with HugeIcons
    ├── student_avatar.dart    # Outlined circular avatar using offline assets
    ├── floating_nav_bar.dart  # Floating notched bottom bar + centered + button
    ├── home_screen.dart       # Campus feed + My plans tab + PopScope + empty states
    ├── hangout_card.dart      # Card UI, SpotsPill, attendee stack, Join/Going/Full/Manage actions
    ├── detail_sheet.dart      # Who's going + note + Join/Leave or Edit/Cancel
    ├── hangout_form_sheet.dart # Create/Edit hangout sheet with validation & sticky footer
    ├── filter_sheet.dart      # Sort & filter bottom sheet
    └── student_sheet.dart     # Switch demo student & reset week-1 data

test/
├── hangout_logic_test.dart    # Rules, multi-user full guard, undo-leave, persistence tests
└── app_widget_test.dart       # Live join update, filter, overflow & text-scale widget tests

integration_test/
└── app_flow_test.dart         # End-to-end flow verified on Android Emulator & iOS Simulator

docs/screenshots/
├── android/                   # 5 Android screenshots
└── ios/                       # 5 iOS screenshots
```
