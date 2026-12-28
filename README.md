# VMP Messenger — Android Retention Demo

A 4-screen clickable Flutter Android prototype built for the **Avian BPO & IT** Android retention exercise (*"Bring new users back"*). The demo translates findings from a live audit of **VMP Messenger** (`com.vmpmessenger.app`) into a zero-blocker first-session experience focused on earning a genuine reply before asking for OS permissions or monetization.

> [!NOTE]
> For the full retention funnel analysis, live Android audit findings, and prioritized roadmap (Priorities #1–#5), see [`RETENTION_PLAN.md`](RETENTION_PLAN.md).

## Retention Targets

Baseline cohort metrics per 1,000 new Android installs:

| Metric | Current | Target | Primary Drop-Off Leak |
| :--- | :---: | :---: | :--- |
| **D1 Retention** | 30.0% (300) | **50.0% (500)** | Pre-value paywall, cold notification denial, dead-end first session |
| **D7 Retention** | 15.6% (156) | **30.0% (300)** | Generic `"hey"` openers with no reply, cluttered inbox, weak habit loop |
| **D30 Retention** | 4.3% (43) | **15.0% (150)** | Low trust/signal quality, monetization fatigue, no durable social ritual |

## Live Audit → Demo Mapping

| VMP Android Audit Finding | How This Demo Addresses It |
| :--- | :--- |
| **Stacked pre-value blockers** — VIP Paywall (`BDT 120 / 3 mo`) + cold Android 13+ notification dialog + `Stay safe` + `New to Meet?` tour before seeing one person | Zero pre-value blockers; opens directly into a skippable **What are you into?** screen with a **Live Nearby Preview** |
| **Missing interest profiling & distance/activity mismatch** — no hobbies step; `Gazipur · 50mi` filter returned a `175mi away`, `Active 1 day ago` match | Local Dhaka & Gazipur profiles (`3–11 km`, configurable `10 / 20 / 50 km` cap), active & face-verified default filter, interest-ranked swipe deck, and **Daily 5 Vibe Picks** |
| **Generic `"hey"` dead-end opener** — no shared context to spark a reply | Context-aware 1-tap icebreakers generated from shared interests + `{area}`, paired with distinct multi-turn simulated replies |
| **Cluttered Day-0 inbox & split chat UIs** — E2E 6-digit PIN card, `VMP Pass [AD]`, upsells, and a separate Telegram-style Support chat | Clean **Chats** inbox with a `New Matches` rail, minimal `All / Matches / Support` filters, and one shared `UnifiedChatScreen` for both Match threads and `VMP Support ✓` |
| **Cold OS notification denial** — `POST_NOTIFICATIONS` shown on top of a paywall | **Just-in-Time** permission card shown only after sending a first match message, triggering a real Android shade notification (`vmp_reply_alerts`) that deep-links directly into `/chat/:threadId` |

## Interactive Walkthrough (4-Screen Flow)

| Route | Screen | Key Capabilities |
| :--- | :--- | :--- |
| `/onboarding`<br>`/edit-interests` | `InterestOnboardingScreen` | 12 curated local interest chips (`Travel`, `Coffee`, `Tech`, `Cricket`, etc.), live **Active People Nearby** preview card, `Skip for now`, and pushable **Edit your vibe** mode |
| `/meet` | `MeetFeedScreen` | **`For you`** Tinder-style swipe deck (`flutter_card_swiper`) with Rewind, Pass, Vibe (icebreaker), and Like controls; `ProfileDetailSheet`; **`It's a Match!`** overlay with shuffleable icebreakers; `EmptyDeckView` with review-passed action; **`Daily Picks`** featured hero + 2×2 grid; and **`Reset Demo`** confirmation dialog |
| `/chats` | `UnifiedInboxScreen` | Horizontal **`New Matches`** rail for unmessaged matches (automatically promotes into the message list on first send), `All / Matches / Support` filter chips, timestamps, and `Alerts on` status badge |
| `/chat/:threadId` | `UnifiedChatScreen` | Shared dark UI for both Match conversations and **`VMP Support ✓`**, `IcebreakerChipsBar`, typing indicator with distinct multi-turn contextual replies, per-thread `JitNotificationCard`, and real Android local notifications (5s auto + AppBar bell trigger) with cold/warm deep-linking |

## Architecture & Tech Stack

Feature-first layout wired with `MultiProvider` and `GoRouter` (`StatefulShellRoute.indexedStack` for `Meet` and `Chats`, plus root-level `/chat/:threadId` deep-linking so Back always returns cleanly to the inbox).

```text
├── assets/
│   └── images/                  # 5 offline-bundled portraits (profile_1.jpg–profile_5.jpg)
├── lib/
│   ├── main.dart                # Orientation lock, system UI styling, PreferencesService init
│   ├── app/
│   │   ├── app.dart             # MultiProvider + notification init & cold-start deep-link handler
│   │   ├── app_router.dart      # GoRouter routes & openChatDeepLink()
│   │   └── main_shell_screen.dart
│   ├── core/
│   │   ├── services/            # LocalNotificationService, PreferencesService
│   │   ├── theme/               # AppColors, AppSpacing (radii/sizes), AppTypography, AppTheme
│   │   ├── utils/               # Relative/chat time formatting
│   │   └── widgets/             # VmpAvatar, badges, glass card, gradient button, background glow
│   └── features/
│       ├── onboarding/          # Interest catalog, OnboardingProvider, onboarding/edit screen
│       ├── meet/                # MockProfiles, MeetProvider, swipe deck, Daily Picks, match overlay
│       └── chat/                # Unified thread/message models, ChatProvider, inbox, chat, JIT card
└── test/
    ├── meet_ranking_test.dart   # Ranking, filters, distance cap, deck rewind/reset & persistence
    ├── chat_flow_test.dart      # Unified support/match threads, JIT gating, multi-turn & persistence
    └── widget_smoke_test.dart   # End-to-end 4-screen swipe → match → chat → inbox → empty deck test
```

### Core Packages

| Package | Version | Purpose |
| :--- | :--- | :--- |
| `provider` | `^6.1.6` | Feature-first state management (`OnboardingProvider`, `MeetProvider`, `ChatProvider`) |
| `go_router` | `^18.2.1` | Shell tab navigation, `/edit-interests`, and notification deep-linking |
| `flutter_card_swiper` | `^7.2.0` | Tinder-style swipe deck with Rewind / Pass / Vibe / Like controls |
| `flutter_local_notifications` | `^23.2.0` | Real Android notification channel (`vmp_reply_alerts`) and tap payload routing |
| `permission_handler` | `^13.1.1` | Just-in-Time Android 13+ `POST_NOTIFICATIONS` request & status checks |
| `shared_preferences` | `^2.5.6` | Local persistence for interests, swipes, matches, filters, and chat threads |
| `google_fonts` | `^9.0.0` | Plus Jakarta Sans typography (runtime fetching disabled in tests) |
| `flutter_animate` | `^4.5.2` | Micro-interactions and screen transitions |
| `material_ui` | `^1.1.0` | UI components and theme primitives |

### Engineering Notes

- **Offline-first mock data:** All 6 profiles across Dhaka & Gazipur (`3–11 km`) are bundled locally in `lib/features/meet/data/mock_profiles.dart`. Five use local portrait assets (`assets/images/profile_1.jpg`–`profile_5.jpg`); the sixth (`Samira Islam`) demonstrates the stylized monogram fallback.
- **Persistent demo state:** Onboarding selections, swipe history, matches, distance/activity filters, notification prompt state, and chat messages persist across app restarts via `SharedPreferences`.
- **Safe test execution:** `LocalNotificationService` guards all Android platform calls so headless widget tests and non-Android environments run without plugin errors.

## Getting Started

### Prerequisites

- **Flutter SDK** compatible with Dart `^3.14.3`
- **Android SDK** (`minSdk 24`, `compileSdk 37`) and **JDK 17** (core library desugaring enabled for `flutter_local_notifications`)
- An **Android device or emulator** (Android 13 / API 33+ recommended to experience the live `POST_NOTIFICATIONS` runtime prompt)

### Install & Run

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run on a connected Android device or emulator
flutter run

# 3. Build a release APK (uses debug signing config by default)
flutter build apk --release
```

> [!TIP]
> **Testing the Just-in-Time notification flow:** Complete onboarding → like an active match on **Meet** → tap **Send Icebreaker & Chat** → tap **Enable alerts** on the in-chat card to trigger the real Android 13+ `POST_NOTIFICATIONS` dialog. A simulated reply notification fires automatically after 5 seconds (or on demand via the AppBar bell icon) and deep-links straight back into the thread. Use the **Reset** icon in the **Meet** AppBar at any time to clear state back to Day 0.

## Testing & Verification

```bash
# Static analysis
flutter analyze

# Unit + end-to-end widget smoke tests
flutter test
```

| Test File | Coverage |
| :--- | :--- |
| [`test/meet_ranking_test.dart`](test/meet_ranking_test.dart) | Shared-interest ranking, active/verified filter, `10 / 20 / 50 km` distance cycle, tailored icebreakers, Daily Picks 5-card cap, swipe/rewind/review-passed/reset semantics, and `SharedPreferences` persistence |
| [`test/chat_flow_test.dart`](test/chat_flow_test.dart) | Seeded `VMP Support` unified thread, `New Matches` promotion, safe empty-thread removal, per-thread JIT prompt gating, distinct multi-turn contextual replies, reset timer cleanup, and persistence |
| [`test/widget_smoke_test.dart`](test/widget_smoke_test.dart) | Full 4-screen flow: onboarding → `/edit-interests` → pass/rewind/like → match overlay → unified chat + JIT card + timestamps → inbox `New Matches` rail & Support thread → empty deck → Daily Picks → `Reset Demo` |

## Related Documentation

- [`RETENTION_PLAN.md`](RETENTION_PLAN.md) — Funnel breakdown, live VMP Messenger Android audit findings, interview template, Top 5 prioritized retention initiatives, and technical architecture summary.
