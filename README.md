# SBCoach

Snowboard Coach: learn skateboard basics, then train snowboard fundamentals (edge change, C-turn, S-turn) on a skateboard, with your iPhone as the coach.

- Design: [EN](doc/design-doc-en.md) · [繁中](doc/design-doc-zh-tw.md)
- V1 plan: [EN](doc/plan-v1-en.md) · [繁中](doc/plan-v1-zh-tw.md)

## Layout

```
App/                    iOS app (SwiftUI): views, CoreMotion, speech, storage
Packages/SBCoachKit/    Platform-independent core: lessons, signal processing, analysis
project.yml             XcodeGen spec for SBCoach.xcodeproj (not committed)
```

All the logic lives in `SBCoachKit`, which has no iOS-only dependencies, so it builds and tests anywhere Swift runs. The app is a thin layer on top.

## Develop

Requirements: Xcode 16+ (Swift 6 toolchain, iOS 17+ SDK) and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
make open          # generate SBCoach.xcodeproj and open it in Xcode
make test          # run SBCoachKit unit tests (Command Line Tools are enough)
make test-docker   # run the same tests on Linux in Docker
```

### Tuning thresholds on real rides

Record a run in the app (Settings → Sensor check → Record, or any practice run), share the CSV to your Mac, then:

```sh
cd Packages/SBCoachKit
swift run sbcoach-analyze ~/Downloads/2026-12-20_101500_B4.csv --lesson B4 --board surfskate --mount board
```

It prints the detected edge segments, edge changes and the drill score. Adjust `Sources/SBCoachKit/Resources/BoardProfiles.json` until it matches what really happened (film the run to compare).
