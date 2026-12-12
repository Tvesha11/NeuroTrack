<p align="center"><img src="docs/logo.png" width="112" alt="NeuroTrack logo"></p>

<h1 align="center">NeuroTrack</h1>
<p align="center"><b>Learns your normal. Notices when something changes.</b><br>
A research screening app that tracks sleep, movement and cognition against each person's own baseline —
with Jugnu, a little firefly companion, and a meadow that grows as you look after yourself.
An app on phones, a website in the browser, from one Flutter codebase.</p>

<p align="center">
<img src="docs/screenshots/welcome.jpg" width="190">
<img src="docs/screenshots/today-light.jpg" width="190">
<img src="docs/screenshots/checkin.jpg" width="190">
<img src="docs/screenshots/breathe.jpg" width="190">
</p>
<p align="center">
<img src="docs/screenshots/insights.jpg" width="190">
<img src="docs/screenshots/play.jpg" width="190">
<img src="docs/screenshots/calm.jpg" width="190">
<img src="docs/screenshots/task.jpg" width="190">
</p>
<p align="center">
<img src="docs/screenshots/web-today.jpg" width="780"><br>
<img src="docs/screenshots/web-landing.jpg" width="386">
<img src="docs/screenshots/web-insights.jpg" width="386">
</p>

> NeuroTrack is a research screening tool. It never says "you have a disease". It learns a person's own
> normal over two weeks, then flags sustained drift from it as *worth monitoring* — a signal, not a diagnosis.

---

## Contents

1. [Run it](#run-it)
2. [Firebase](#firebase)
3. [Website, privacy policy and account deletion](#website-privacy-policy-and-account-deletion)
4. [Two layouts, one codebase](#two-layouts-one-codebase)
5. [What's in the app](#whats-in-the-app)
6. [Jugnu and the meadow](#jugnu-and-the-meadow)
7. [How the baseline works](#how-the-baseline-works)
8. [Design system — Meadow Glass](#design-system--meadow-glass)
9. [Project structure](#project-structure)
10. [Tests and tooling](#tests-and-tooling)
11. [Research data and privacy](#research-data-and-privacy)
12. [Known limitations and next steps](#known-limitations-and-next-steps)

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
| Email/Password sign-in (Google sign-in is hidden in the app for now) | ✅ enabled (checked 12 Dec 2026) |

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

## Website, privacy policy and account deletion

One folder holds the whole website, ready for GitHub Pages:

| Address | What it is | Source |
|---|---|---|
| `/` | The NeuroTrack web app | `lib/` (Flutter) |
| `/privacy-policy/` | The privacy policy — the URL for Play Console and App Store Connect | `web/privacy-policy/index.html` |
| `/delete-account/` | Delete an account on the web: sign in, then delete the account and all its data, or only the data. Google Play's *Delete account URL* | `web/delete-account/index.html`, `web/site/delete-account.js` |

```bash
tool/build_github_pages.sh     # flutter build web → github-pages/ (relative base href, .nojekyll)
```

Upload the **contents** of `github-pages/` to the root of the branch GitHub Pages serves (Settings → Pages →
Deploy from a branch). The folder is rebuilt from scratch each time and is git-ignored. Because the base href is
relative, the same folder works at `https://<user>.github.io/<repo>/`, on a custom domain or on Firebase Hosting.

Before publishing:

1. Replace `{{CONTACT_EMAIL}}` and `{{DEVELOPER_NAME}}` in `web/privacy-policy/index.html` and
   `web/delete-account/index.html` (the build warns while they are left in). The developer name should match the
   Play Store listing.
2. The phone apps link to `https://tvesha11.github.io/NeuroTrack/` (`siteUrl` in
   `lib/features/common/site_links.dart`). If the site lives elsewhere, build the apps with
   `--dart-define=SITE_URL=https://…/`. The web app always links to the pages beside it.
3. Add the Pages domain (e.g. `tvesha11.github.io`) under Firebase → Authentication → Settings → Authorized
   domains, for Google sign-in and email links on the website.

The pages are static HTML and CSS in the app's Meadow Glass style: Nunito and Inter subset to WOFF2 in
`web/site/fonts`, and Jugnu rendered from the app's own painter by `tool/render_site_art_test.dart`. The deletion
page uses the Firebase JS SDK with the same project and an in-memory session, and deletes in the same order as
the app — tasks, sleep, check-ins, profile, then the sign-in. The Firestore rules already let an owner delete
their own documents, so no server code is needed. The app links to the policy from the welcome page, sign-up,
the consent step, Profile → Your data and the website footer.

## Two layouts, one codebase

| | Phone (app) | Browser, tablet, desktop (≥ 840 px — website) |
|---|---|---|
| Navigation | Floating liquid-glass **capsule tab bar**; content scrolling behind it is blurred | Frosted **top bar**: logo, sections in a glass capsule, *Check-in*, avatar |
| Pages | iOS large titles that collapse into a blurred glass header | Website page headers, centred 1180 px column, multi-column bento layouts, footer |
| Signed out | Animated opening → welcome: Jugnu over the meadow above the sign-in buttons | The meadow as a backdrop behind a centred glass sign-in card |
| Today | The living meadow full-bleed under the status bar; Jugnu's status card rests on the grass | The meadow as a large card beside Today's three, then a bento of your normal and the calm corner |
| Sign in / up | Full-screen forms | Two-pane: twilight brand panel + form at reading width |
| Sheets | Glass bottom sheets | Centred glass dialogs |
| Tasks | Full screen | A phone-sized stage centred on screen, so targets and stimuli keep their size |
| Input | Touch, haptics | Hover states, pointer cursor, keyboard focus rings, Enter/Space activation |

The switch lives in `Layout.isWide` (`lib/core/theme/tokens.dart`). Phones stay in portrait; tablets and
browsers rotate and resize freely.

## What's in the app

| Screen | What it does |
|---|---|
| **Opening** | The logo draws itself on a light aurora — the meadow rises, Jugnu's trail draws and the firefly lights up — then the wordmark and promise fade in (app only) |
| **Welcome / Sign in / Sign up / Reset** | The only signed-out page: Jugnu over a sunny meadow, email/password (Google sign-in hidden for now: `googleSignInEnabled` in `auth_widgets.dart`), password-strength meter, inline errors, autofill |
| **Verify email** | Email accounts must open their verification link before anything else (profile, tasks, data). Checks again every 5 s and on returning to the app; resend with a 30 s cooldown; “Use a different account” signs out |
| **Profile setup** | Age, dominant hand, education (LASI-style), Colour Clash language, explicit consent |
| **Today** | The living meadow and Jugnu, **Today's three** (check in · sleep log · today's tasks) with a sky-progress bar, your normal (activity rings), your three signals, the calm corner |
| **Inner-weather check-in** | "How's your inner weather?" — five skies, energy, stress, optional context tags (tired, unwell, caffeine, …) and one good thing. On heavy days: a calm minute and where to find support |
| **Calm corner** | Guided breathing — physiological sigh, box, 4-7-8, resonance — with a liquid-glass orb and haptics, plus 5-4-3-2-1 grounding. Not measured |
| **Play** | Daily check-in banner, a bento grid of the six tasks filterable by domain, and the calm corner |
| **Task intro → task → results** | How to play, what it measures, the science; results compared with *your* normal |
| **Sleep** | Last-night hero, 4-7-8 wind-down, 7-night range chart, four sleep signals, history, manual log, **Bedside Mode** |
| **Insights** | **Your week** (days you showed up, your usual sky, your steadiest signal, the sky day by day, good things), then the combined trend with a shaded "your normal" band, per-domain trends and drill-downs |
| **The experiment** | Single domain vs combined: day-to-day noise and change detectability on the user's own data |
| **Profile** | Haptics, language, research-sharing toggle, privacy policy, CSV export (tasks, nights, check-ins), delete data/account |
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

## Jugnu and the meadow

The Today screen is a small living world rather than a dashboard, drawn entirely in code —
`lib/core/widgets/meadow_scene.dart` and `lib/core/widgets/companion.dart`. Its companion, **Jugnu** (Hindi for
firefly), carries the logo's spark as its lantern: the little light NeuroTrack watches over.

| What you see | What drives it |
|---|---|
| **The sky** — sunny, partly sunny, cloudy, rainy, stormy | Today's inner-weather check-in (self-report) |
| **Clouds parting**, rain easing, the sun climbing the progress bar | **Today's three**: check in, log sleep, play today's tasks (partial credit per task) |
| **A rainbow** and a proud Jugnu | All three done |
| **The meadow** — flowers, trees, a pond, a pine, butterflies; fireflies at night | Days you showed up (any task, night or check-in). The next milestone is shown on the status card |
| **Jugnu's lantern** glowing brighter, then lit antennae | The 14-day learning period; its antennae light up once your baseline is ready |
| **Night meadow** — stars, moon, fireflies | Dark appearance (off for now: the app is light only) |

Ground rules:

- **Jugnu reflects how you say you feel — never your results.** A "worth monitoring" signal must not make the
  companion look upset; the clinical signal lives in the status pills and charts with careful wording.
- **No streaks, no guilt.** Missing a day breaks nothing; the app counts days you showed up this week instead.
- **Heavy days are met with kindness.** Rainy or stormy check-ins offer a calm minute and point to Tele-MANAS
  (14416, free, 24×7, many Indian languages) and 112 in an emergency.
- The check-in is also **research context**: tiredness, illness, pain, caffeine, alcohol and new medication
  are classic explanations for a dip in reaction time or sleep, so they are stored as stable tags.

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

## Design system — Meadow Glass

Built with the project's `.claude/skills` (ui-ux-pro-max: nature-green + sunshine palette family, rounded
"mascot app" type pairing, accessibility and motion rules): **Liquid Glass** for navigation and controls over a
**sky-to-meadow** page, bold story blocks for the week, and rich gradient pills for calm tools.

| Token | Value |
|---|---|
| Typography | **Nunito** (rounded — titles, headings, buttons, numbers) + **Inter** (reading text), bundled in `assets/fonts` (Nunito under the SIL OFL, `assets/fonts/Nunito-OFL.txt`) |
| Backgrounds | Morning sky `#EAF4FB` fading to meadow `#EEF6E9`. **Light only for now** — the dark palette (night meadow `#0E1726` → `#070C17`) stays in `palette.dart`; `themeMode` in `lib/app.dart` turns it back on |
| Brand | Meadow green `#2FA36B` · sky `#4FA7EE` · sunshine `#F6B93B` · blossom `#F27BA0` · navy ink `#1E2A40` |
| Domains | Sleep `#4A74DD→#8AB4F5` (night sky) · Movement `#2FA36B→#7BD49A` (meadow) · Cognition `#EE6F95→#F7A77E` (blossom) |
| Status | Steady `#2FB57A` · Better `#3B9BEF` · Shift `#F2B13E` · Monitor `#EE6E86` · Learning `#8FA6C4` |
| Primary button | Meadow `#219A5F→#146E44` (white label ≥ 4.5:1 without correction) |
| Tabs | Each tab has its own tint: Today sunshine, Play meadow, Sleep night blue, Insights blossom, Profile sky |
| Shape | iOS continuous corners via `RoundedSuperellipseBorder` / `ClipRSuperellipse` |
| Contrast | Every text token (on page, glass and sheets), status ink, white-on-colour pair, story block and calm pill is ≥ 4.5:1, and large text on every sky ≥ 3:1 — enforced by `test/design_system_test.dart` |

**The measurement stage is frozen.** Tasks render with `NTPalette.task`, `TaskType` (Outfit) and each task's
`stage` colours — the exact values the tasks were validated with — so the redesign changes tiles, intros and
results but not a single stimulus. `test/design_system_test.dart` fails if any of them change.

Signature components (`lib/core/widgets/`):

- **`MeadowScene`** — sky by weather, clouds, rain, rainbow, layered hills, growth by days, night meadow; Jugnu hovering over the grass.
- **`Companion`** — Jugnu, a firefly in a hood the colours of the logo, whose lantern is the logo's spark: six expressions (antennae perk up or droop), a glow that grows through the learning period, lit antennae once the baseline is ready; hovers, flutters, glows and blinks; hugs its lantern, which lights its hood from below and sends up drifting motes of light. The name lives in one constant, `companionName`.
- **`GlassSurface`** — translucent body, glossy top sheen, soft lower shade and a specular rim; optional vibrancy blur.
- **`CapsuleNavBar`** — floating liquid-glass tab bar whose lens stretches between tabs; `inline` on the website.
- **`NTPage`** — iOS large titles or a full-bleed `hero` on phones; website headers, centred columns and the footer when wide.
- **`CalmRow`**, **`StepScale`**, **`NTBanner`**, **`GameTile`**, **`ActivityRings`**, **`TrendChart`**, **`Sparkline`**.

The **logo** is Jugnu's light over the meadow: a firefly rises from two rolling hills leaving a trail of dots —
one for each day noticed — and glows at the top of its flight. The hill line is your normal, the trail is what
NeuroTrack tracks, the light is you. No lettering. It is drawn by `NeuroMarkPainter` (`lib/core/widgets/logo.dart`),
the same code that renders the app icons, splash screens and the opening; the Play and About banners carry the
same hills-and-trail motif (`MeadowTrailArt`).

## Project structure

```
lib/
├── main.dart                     Firebase init → live mode, otherwise Preview
├── app.dart                      MaterialApp + RootGate (app: splash → welcome; web: welcome) → setup → app
├── firebase_options.dart         generated by FlutterFire for neurotrack-79634
├── core/
│   ├── theme/                    tokens (incl. Layout breakpoints), palette (light/dark), typography, ThemeData
│   ├── utils/                    robust stats, dates, SVG path parser, haptics
│   └── widgets/                  glass, buttons, fields, aurora, meadow scene, companion (Jugnu), nav bar, page, banners, logo, charts/, art/
├── data/
│   ├── models/                   domains, features catalogue, tasks, sessions, sleep, inner weather, profile
│   └── services/                 baseline engine, Today's three + Your week, auth, repositories, demo data
├── state/providers.dart          Riverpod: auth → profile/sessions/sleep/moods streams → BaselineReport, rituals, week
└── features/
    ├── shell/                    tab host, website top bar + footer
    ├── splash/ auth/ setup/
    ├── home/ mood/ calm/ play/ games/ sleep/ insights/ profile/
    └── common/                   avatar, launch helpers, shared profile form, plain-language copy
web/
├── index.html                    the web app's loader
├── privacy-policy/ delete-account/   static website pages (see "Website, privacy policy and account deletion")
└── site/                         their shared CSS, deletion script, fonts and art
firestore.rules                   per-user access, immutable task records, validated sleep entries
tool/                             brand-asset and companion/meadow renders, screenshot harnesses, GitHub Pages build
test/                             statistics, baseline engine, wellbeing logic, flows, layouts, contrast + frozen stage
```

## Tests and tooling

```bash
flutter analyze                                  # static analysis (clean)
flutter test                                     # 38 tests: stats, baseline engine, wellbeing, flows, layouts, contrast
flutter test tool/screenshots_test.dart          # phone screens → build/screenshots/
flutter test tool/screenshots_web_test.dart      # website (desktop + mobile browser) → build/screenshots/web_*
flutter test tool/screenshots_games_test.dart    # opening + every task ready and mid-play (frozen stage)
flutter test tool/render_brand_test.dart         # re-exports logo/icon PNGs into assets/branding/
flutter test tool/render_logo_sheet_test.dart    # logo at icon sizes, adaptive layers, opening stages → build/screenshots/
flutter test tool/render_companion_test.dart     # Jugnu's moods and glow + meadow weathers → build/screenshots/
flutter test tool/render_site_art_test.dart      # Jugnu for the website pages → web/site/img/
dart run flutter_launcher_icons                  # regenerate app + web icons from assets/branding
dart run flutter_native_splash:create            # regenerate native launch screens
flutter build web                                # production website → build/web
tool/build_github_pages.sh                       # website + privacy policy + account deletion → github-pages/
```

## Research data and privacy

Firestore layout:

```
users/{uid}                       profile, consentScreening, consentResearch, consentAt
users/{uid}/sessions/{id}         game, domain, startedAt, durationMs, features{…}, meta{…}
users/{uid}/sleep/{yyyy-MM-dd}    bedtime, wakeTime, awakenings, restlessness, quality, source, movementIndex
users/{uid}/moods/{yyyy-MM-dd}    at, weather, energy (1–5), stress (1–5), tags[], goodThing
```

- Security rules allow each signed-in person to read and write **only their own** documents. Task sessions
  are immutable once written.
- For the 30–50 volunteer study, export with the Firebase Admin SDK (which bypasses client rules) and include
  only users where `consentResearch == true`. Strip `email`, `name` and `photoUrl` before analysis, and drop
  `moods/*.goodThing` — it is a private free-text note. Weather, energy, stress and tags are the research context.
- Check-in rules accept only known skies, 1–5 scales, at most 12 tags and a note of at most 200 characters.
- Calm-corner sessions are kept on the device only (self-care, not research data).
- Participants can copy their own data as CSV, delete all data, or delete their account from Profile — or delete
  their account on the website at `/delete-account/`. The public privacy policy is at `/privacy-policy/`.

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
- **Reminders** (daily check-in notifications) are not implemented yet — they would help adherence, and would
  pair naturally with Today's three.
- **Inner weather is self-report.** It adds context to the baseline but is not a validated mood instrument; a
  study could add PHQ-2/GAD-2 alongside it if mood itself becomes an outcome.
- **Support numbers are text**, not tap-to-call yet (`url_launcher` is in the app for website links), and are
  India-specific.
- **Stroop words** in each Indian language should be confirmed by a native reader before the study.
- **Validation is still to be done:** benchmarking Key Rhythm against PhysioNet neuroQWERTY, movement against
  published gait studies, and clinical review of tasks and "worth monitoring" language (ideally NIMHANS).
- Firebase writes wait at most 4 s for server acknowledgement; offline, data is kept in Firestore's local
  cache and syncs later.
