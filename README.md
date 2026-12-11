# SBCoach

Snowboard Coach: learn skateboard basics, then train snowboard fundamentals (edge change, C-turn, S-turn) on a skateboard, with your iPhone as the coach.

- Design: [EN](doc/design-doc-en.md) · [繁中](doc/design-doc-zh-tw.md)
- V1 plan: [EN](doc/plan-v1-en.md) · [繁中](doc/plan-v1-zh-tw.md)
- S-turn improvement plan: [EN](doc/plan-s-turn-en.md) · [繁中](doc/plan-s-turn-zh-tw.md)
- TestFlight checklist: [EN / 繁中](doc/testflight-checklist.md)
- Shipping on iOS (developer account, signing, TestFlight, App Store, CI): [EN](doc/ios-onboarding.md)
- Install on your own iPhone, one step, and the 7-day refresh: [EN](doc/install-on-iphone.md) · [繁中](doc/device-and-app-store-zh-tw.md)
- 在自己的 iPhone 上測試（MacBook + VS Code）與上架 App Store：[繁中](doc/device-and-app-store-zh-tw.md)

## What V1 does

- 13 bilingual lessons (EN / 繁中): skateboard basics A0–A6, snowboard-on-skateboard drills B1–B6, with YouTube videos
- Voice-guided calibration that works with the phone under the board or in a pocket, on a surfskate or a regular skateboard. In a pocket the ride runs hands-free and keeps recording with the screen locked
- Rule-based scoring of edge holds, edge changes, C-turns and S-turns; one tip per run, edge-angle and turn-path charts
- Fully offline (except YouTube), no accounts, no third-party SDKs; data stays on the device

## Layout

```
App/                    iOS app (SwiftUI): views, CoreMotion, speech, storage
AppTests/               app unit and integration tests (Simulator)
UITests/                UI tests (Simulator)
doc/                    design doc, plans, TestFlight checklist, iOS onboarding
Packages/SBCoachKit/    Platform-independent core: lessons, signal processing, analysis
project.yml             XcodeGen spec for SBCoach.xcodeproj (not committed)
scripts/                app icon, CLI smoke test, CI helpers, screenshots, version bump
fastlane/metadata/      App Store listing text (EN, 繁中) and review notes
site/                   landing page, privacy policy and support pages (GitHub Pages)
```

All the logic lives in `SBCoachKit`, which has no iOS-only dependencies, so it builds and tests anywhere Swift runs. The app is a thin layer on top.

## Develop

The app runs on iOS 15 and later (iPhone 6s and newer). To build: Xcode 16+ (Swift 6 toolchain) and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
make open          # generate SBCoach.xcodeproj and open it in Xcode
make test          # SBCoachKit unit and integration tests (Command Line Tools are enough)
make test-docker   # the same tests on Linux in Docker
make test-cli      # smoke test of the sbcoach-analyze tool
make unit-test     # app unit and integration tests on a Simulator (SIM="iPhone 17")
make ui-test       # UI tests on a Simulator
make build-release # unsigned Release build for a device
make device        # build, install and open on your iPhone (iOS 17+); rerun to restart the 7 days
make ci            # everything CI runs except the UI tests
make screenshots   # App Store screenshots (EN, 繁中) on a 6.9" Simulator → build/screenshots/
make bump                          # raise the build number (before every upload)
make bump VERSION=0.2.0            # new store version, and build number + 1
make upload TEAM=<Team ID>         # archive and upload to App Store Connect (paid developer account)
```

### Tuning thresholds on real rides

Record a run in the app (Settings → Sensor check → Record, or any practice run), share the CSV to your Mac, then:

```sh
cd Packages/SBCoachKit
swift run sbcoach-analyze ~/Downloads/2026-12-20_101500_B4.csv --lesson B4 --board surfskate --mount board
```

It prints the detected edge segments, edge changes and the drill score. Adjust `Sources/SBCoachKit/Resources/BoardProfiles.json` until it matches what really happened (film the run to compare).
