<p align="center"><img src="docs/logo.png" width="112" alt="NeuroTrack logo"></p>

<h1 align="center">NeuroTrack</h1>
<p align="center"><b>Learns your normal. Notices when something changes.</b><br>
A research screening app that tracks sleep, movement and cognition against each person's own baseline —
an app on phones, a website in the browser, from one Flutter codebase.</p>

<p align="center">
<img src="docs/screenshots/opening.jpg" width="190">
<img src="docs/screenshots/today.jpg" width="190">
<img src="docs/screenshots/play.jpg" width="190">
<img src="docs/screenshots/task.jpg" width="190">
</p>
<p align="center">
<img src="docs/screenshots/insights.jpg" width="190">
<img src="docs/screenshots/sleep.jpg" width="190">
<img src="docs/screenshots/experiment.jpg" width="190">
<img src="docs/screenshots/today-light.jpg" width="190">
</p>
<p align="center">
<img src="docs/screenshots/web-landing.jpg" width="780"><br>
<img src="docs/screenshots/web-today.jpg" width="386">
<img src="docs/screenshots/web-today-dark.jpg" width="386">
</p>

> NeuroTrack is a research screening tool. It never says "you have a disease". It learns a person's own
> normal over two weeks, then flags sustained drift from it as *worth monitoring* — a signal, not a diagnosis.

---

## Contents

1. [Run it](#run-it)
2. [Firebase](#firebase)
3. [Two layouts, one codebase](#two-layouts-one-codebase)
4. [What's in the app](#whats-in-the-app)
5. [How the baseline works](#how-the-baseline-works)
6. [Design system — Serene Glass](#design-system--serene-glass)
7. [Project structure](#project-structure)
8. [Tests and tooling](#tests-and-tooling)
9. [Research data and privacy](#research-data-and-privacy)
10. [Known limitations and next steps](#known-limitations-and-next-steps)

---

## Run it

```bash
flutter pub get
flutter run -d chrome          # the website
flutter run                    # pick an iPhone / Android device or simulator for the app
```

Requirements: Flutter 3.44+ (Dart 3.12), Xcode 26 for iOS (deployment target iOS 15), Android SDK 36 with
minSdk 23.

If Firebase can't start (for example, offline on first launch), the app falls back to **Preview mode**:
sign-in is simulated and you get 24 days of synthetic demo data, so every screen can still be explored.
Preview data never leaves the device.

## Firebase

The app is connected to the Firebase project **Neurotrack** (`neurotrack-79634`).

| Step | Status |
|---|---|
| Android app `com.athena.neurotrack`, iOS app `com.athena.neurotrack`, Web app registered | ✅ done (`flutterfire configure`) |
| `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` | ✅ generated |
| Cloud Firestore API | ✅ enabled |
| Firestore database | ⬜ **to do** — see 1 below |
| Security rules (`firestore.rules`) | ⬜ **to do** — see 1 below |
| Email/Password and Google sign-in | ⬜ **to do** — see 2 below |

### 1. Create the database and deploy the rules

Firebase console → **Firestore Database → Create database** → *Production mode* → location
**asia-south1 (Mumbai)** (participants and the clinical partner are in India; `firebase.json` pins this
region). Then deploy the owner-only rules:

```bash
firebase deploy --only firestore:rules,firestore:indexes --project neurotrack-79634
```

Or from the terminal in one go:

```bash
firebase firestore:databases:create "(default)" --location=asia-south1 --project neurotrack-79634
firebase deploy --only firestore:rules,firestore:indexes --project neurotrack-79634
```

### 2. Turn on sign-in

Firebase console → **Authentication → Get started → Sign-in method**:

- Enable **Email/Password**.
- Enable **Google** and choose a support email.

Then refresh the generated config so it includes the Google OAuth client IDs:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=neurotrack-79634 --platforms=android,ios,web \
  --android-package-name=com.athena.neurotrack --ios-bundle-id=com.athena.neurotrack --yes
```

### 3. Google Sign-In on devices

**Android** — register your signing certificate fingerprints (debug now, release/Play signing later):

```bash
cd android && ./gradlew signingReport   # copy SHA-1 and SHA-256 of the debug variant
```

Add both in Firebase console → Project settings → the Android app → *Add fingerprint*.

**iOS** — add the reversed client ID as a URL scheme. Copy `REVERSED_CLIENT_ID` from
`ios/Runner/GoogleService-Info.plist` (present after step 2) into `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR-REVERSED-CLIENT-ID</string>
    </array>
  </dict>
</array>
```

**Web** — Google sign-in uses a popup; `localhost` is authorised by default. Add your hosting domain under
Authentication → Settings → Authorised domains.

## Two layouts, one codebase

| | Phone (app) | Browser, tablet, desktop (≥ 840 px — website) |
|---|---|---|
| Navigation | Floating liquid-glass **capsule tab bar**; content scrolling behind it is blurred | Frosted **top bar**: logo, sections in a glass capsule, theme switch, *Check-in*, avatar |
| Pages | iOS large titles that collapse into a blurred glass header | Website page headers, centred 1180 px column, multi-column bento layouts, footer |
| Signed out | Animated opening → onboarding carousel → welcome | **Landing page**: hero, three signals, how it works, the tasks, the research, privacy |
| Sign in / up | Full-screen forms | Two-pane: twilight brand panel + form at reading width |
| Sheets | Glass bottom sheets | Centred glass dialogs |
| Tasks | Full screen | A phone-sized stage centred on screen, so targets and stimuli keep their size |
| Input | Touch, haptics | Hover states, pointer cursor, keyboard focus rings, Enter/Space activation |

The switch lives in `Layout.isWide` (`lib/core/theme/tokens.dart`). Phones stay in portrait; tablets and
browsers rotate and resize freely.

## What's in the app

| Screen | What it does |
|---|---|
| **Opening page** | The logo draws itself over a living aurora, then the wordmark and promise fade in (app only) |
| **Landing page** | The public website: hero with a live preview card, three signals, steps, tasks, research, privacy |
| **Onboarding** | Four illustrated pages: personal baseline, three signals, "never diagnoses", built for India |
| **Welcome / Sign in / Sign up / Reset** | Google + email/password, password-strength meter, inline errors, autofill |
| **Profile setup** | Age, dominant hand, education (LASI-style), Colour Clash language, explicit consent |
| **Today** | Activity rings for the three domains, plain-language status, rotating 4-minute check-in, streaks |
| **Play** | Daily check-in banner and a bento grid of the six tasks, filterable by domain |
| **Task intro → task → results** | How to play, what it measures, the science; results compared with *your* normal |
| **Sleep** | Last-night hero, 7-night range chart, four sleep signals, history, manual log, **Bedside Mode** |
| **Insights** | Combined trend with a shaded "your normal" band, per-domain trends, drill-down per measure |
| **The experiment** | Single domain vs combined: day-to-day noise and change detectability on the user's own data |
| **Profile** | Appearance (auto/light/dark), haptics, language, research-sharing toggle, CSV export, delete data/account |
| **The science** | Problem, approach, task-to-signal map, data sources, validation plan, goal |

### The six tasks and what they measure

| Task | Domain | Features (direction) |
|---|---|---|
| **Tap Tempo** — alternate two targets, 10 s per hand | Movement | tapping speed ↑, rhythm variability ↓, left–right difference ↓ |
| **Path Tilt** — steer a ball by tilting the phone | Movement | path accuracy ↑, hand tremor (mg) ↓, left–right bend balance ↓ |
| **Key Rhythm** — type two phrases on NeuroTrack's keyboard | Movement | key hold time ↓, hold-time spread ↓, key-to-key time ↓ |
| **Sequence Recall** — Corsi-style spatial span | Cognition | memory span ↑, recall accuracy ↑ |
| **Symbol Sprint** — go / no-go | Cognition | reaction time ↓, reaction variability ↓, impulsive taps ↓ |
| **Colour Clash** — Stroop, 7 languages | Cognition | interference cost ↓, colour accuracy ↑ |
| **Sleep log / Bedside Mode** | Sleep | duration (two-sided), schedule variability ↓, night movement ↓, awakenings ↓ |

Implementation notes that matter for measurement quality:

- Timed responses use raw pointer-down events (no gesture-arena delay) and start the clock in a post-frame
  callback, i.e. when the stimulus actually reaches the screen.
- Tasks always render on the same dark background regardless of app theme, so stimuli look identical
  session to session. Task stimuli colours are deliberately untouched by the app palette.
- Path Tilt uses the same path every session (comparability) and calibrates "level" to however the phone is
  held. Without a motion sensor (e.g. on a computer) it falls back to touch/mouse steering and skips tremor.
- Key Rhythm uses its own keyboard because system keyboards never expose key hold times to apps. The
  phrases are fixed, so nothing personal is typed or stored — only timings.
- Colour Clash runs in English, Hindi, Kannada, Tamil, Telugu, Bengali or Marathi; reading fluency drives the
  Stroop effect, so it should run in the language a person reads most.

## How the baseline works

All of it lives in [`lib/data/services/baseline_engine.dart`](lib/data/services/baseline_engine.dart).

1. **Learn (days 1–14).** For every feature, the baseline is the **median** and a robust spread
   (**MAD × 1.4826**, floored per feature so a very consistent person isn't over-flagged). The first play of
   each task is familiarisation and is excluded. Sparse users get the window extended until 4 baseline
   measurements exist.
2. **Compare (rolling 7 days).** The median of the last 7 days is expressed as a robust z-score against the
   baseline, re-oriented so positive always means *away from healthy* (two-sided for sleep duration).
3. **Combine.** Feature scores are averaged into Sleep, Movement and Cognition, then into one combined signal.
   Improvements can offset only a little (scores are clipped at −1) so they can't mask a decline elsewhere.
4. **Flag gently.** ≥ 1 spread → *Slight shift*; ≥ 2 → *Worth monitoring*. The combined status is never
   allowed to hide a single domain that is clearly worth monitoring.
5. **Test the hypothesis.** For each domain and for the combined signal the app reports day-to-day **noise**
   during learning (lower = steadier) and **detectability** of recent change (shift ÷ noise). This is the
   individual-level version of the study question: *does combining domains track change better than any
   single domain?*

## Design system — Serene Glass

Built with the project's `.claude/skills` (ui-ux-pro-max design-system search, plus its accessibility,
navigation and motion rules): **Liquid Glass** for navigation and controls, a calm **biomimetic aurora** for
backgrounds, and soft analogous colour pairs — iris→sky, sky→sea-glass, apricot→blush — for a soothing,
glossy finish.

| Token | Value |
|---|---|
| Typography | **Outfit** (display, numbers) + **Inter** (text), bundled in `assets/fonts` — works offline |
| Backgrounds | Light pearl `#F3F5FB` · Dark midnight `#0A1020`, each with a slow-breathing aurora |
| Domains | Sleep `#7B83F6→#B39DFF` · Movement `#4DA9F0→#4FD3C2` · Cognition `#FBA873→#F28DB2` |
| Status | Steady `#3FCB97` · Better `#58AEF2` · Shift `#F4BC52` · Monitor `#F2788E` · Learning `#AE9BFF` |
| Banners | Twilight gradients whose first stop always holds white text at ≥ 4.5:1 |
| Shape | iOS continuous corners via `RoundedSuperellipseBorder` / `ClipRSuperellipse` |
| Contrast | Every text token, status ink and white-on-colour pair is ≥ 4.5:1 — enforced by `test/design_system_test.dart` |

Signature components (`lib/core/widgets/`):

- **`GlassSurface`** — translucent body, glossy top sheen, soft lower shade and a specular rim. With `blur`,
  a **vibrancy** backdrop (`frostFilter`: blur + gentle saturation) so colours behind glass stay alive.
- **`CapsuleNavBar`** — floating, nearly clear liquid-glass tab bar; the glossy lens stretches toward its
  destination and swells mid-flight. Its `inline` variant is the website's centre navigation.
- **`NTPage`** — iOS large titles on phones; website page headers, centred columns and the footer when wide.
- **`WebChrome`** — supplies the website top bar and footer (`features/shell/web_chrome.dart`) to every page.
- **`Pressable`** — press-and-spring on touch, hover lift, pointer cursor, focus ring and keyboard activation.
- **`Reveal`** — sections fade up as they scroll into view; instant under reduced motion.
- **`NTBanner`**, **`GameTile`**, **`ActivityRings`**, **`TrendChart`**, **`SleepRangeChart`**, **`Sparkline`**.

The **logo** is a single stroke that enters a baseline orbit, spikes into an "N" like a neural pulse, and
leaves at a *different level than it entered* — learn the normal, notice the change. It is drawn by
`NeuroMarkPainter` (`lib/core/widgets/logo.dart`), the same code that renders the app icons and the opening.

## Project structure

```
lib/
├── main.dart                     Firebase init → live mode, otherwise Preview
├── app.dart                      MaterialApp + RootGate (app: splash → onboarding; web: landing) → setup → app
├── firebase_options.dart         generated by FlutterFire for neurotrack-79634
├── core/
│   ├── theme/                    tokens (incl. Layout breakpoints), palette (light/dark), typography, ThemeData
│   ├── utils/                    robust stats, dates, SVG path parser, haptics
│   └── widgets/                  glass, buttons, fields, aurora, nav bar, page, reveal, banners, logo, charts/, art/
├── data/
│   ├── models/                   domains, features catalogue, tasks, sessions, sleep, profile
│   └── services/                 baseline engine, auth (Firebase + Preview), repositories, demo data
├── state/providers.dart          Riverpod: auth → profile/sessions/sleep streams → BaselineReport
└── features/
    ├── landing/                  the public website
    ├── shell/                    tab host, website top bar + footer
    ├── splash/ onboarding/ auth/ setup/
    ├── home/ play/ games/ sleep/ insights/ profile/
    └── common/                   avatar, launch helpers, shared profile form, plain-language copy
firestore.rules                   per-user access, immutable task records, validated sleep entries
tool/                             brand-asset export and screenshot harnesses (phone + website)
test/                             statistics, baseline engine, layouts and design-system contrast tests
```

## Tests and tooling

```bash
flutter analyze                                  # static analysis (clean)
flutter test                                     # 22 tests: stats, baseline engine, flows, layouts, contrast
flutter test tool/screenshots_test.dart          # phone screens → build/screenshots/
flutter test tool/screenshots_web_test.dart      # website (desktop + mobile browser) → build/screenshots/web_*
flutter test tool/screenshots_games_test.dart    # onboarding pages + every task mid-play
flutter test tool/render_brand_test.dart         # re-exports logo/icon PNGs into assets/branding/
dart run flutter_launcher_icons                  # regenerate app + web icons from assets/branding
dart run flutter_native_splash:create            # regenerate native launch screens
flutter build web                                # production website → build/web
```

## Research data and privacy

Firestore layout:

```
users/{uid}                       profile, consentScreening, consentResearch, consentAt
users/{uid}/sessions/{id}         game, domain, startedAt, durationMs, features{…}, meta{…}
users/{uid}/sleep/{yyyy-MM-dd}    bedtime, wakeTime, awakenings, restlessness, quality, source, movementIndex
```

- Security rules allow each signed-in person to read and write **only their own** documents. Task sessions
  are immutable once written.
- For the 30–50 volunteer study, export with the Firebase Admin SDK (which bypasses client rules) and include
  only users where `consentResearch == true`. Strip `email`, `name` and `photoUrl` before analysis.
- Participants can copy their own data as CSV, delete all data, or delete their account from Profile.

## Known limitations and next steps

- **Website URLs.** Pages don't yet have their own addresses, so the browser's back button and shared links
  don't open a specific page; adding a router (e.g. `go_router`) would give each section a URL.
- **Typing outside the app is not captured.** True background keystroke timing needs a custom system keyboard
  (Android IME / iOS keyboard extension) — a separate, privacy-sensitive project. Key Rhythm measures the same
  timing signal inside the app.
- **No walking/gait test yet.** The Alzheimer's gait comparison needs a phone-in-pocket walking task
  (accelerometer step timing); the sensor plumbing used by Path Tilt is the starting point.
- **Bedside Mode is experimental.** Its movement thresholds are not clinically validated, and phones pause
  sensors for background apps, so it only works with NeuroTrack open and the phone plugged in.
- **Reminders** (daily check-in notifications) are not implemented yet — they would help adherence.
- **Stroop words** in each Indian language should be confirmed by a native reader before the study.
- **Validation is still to be done:** benchmarking Key Rhythm against PhysioNet neuroQWERTY, movement against
  published gait studies, and clinical review of tasks and "worth monitoring" language (ideally NIMHANS).
- Firebase writes wait at most 4 s for server acknowledgement; offline, data is kept in Firestore's local
  cache and syncs later.
