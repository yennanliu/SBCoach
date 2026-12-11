# SBCoach on iOS: from this repo to the App Store

How to take SBCoach from a Simulator build to TestFlight and the App Store, what the repo already
covers, and what someone with the Apple accounts still has to do. The device checks before a beta
are in [testflight-checklist.md](testflight-checklist.md).

Apple's rules change every year, so check the linked pages for current details before you rely on them.

## 1. Where the app stands

| Requirement | State | Where |
|---|---|---|
| Bundle ID | `app.sbcoach.SBCoach` (tests: `…SBCoachTests`, `…SBCoachUITests`) | `project.yml` |
| Minimum iOS, devices | iOS 15 (iPhone 6s and newer), iPhone only, portrait. Xcode 27 cannot target lower | `project.yml` |
| Version / build number | `MARKETING_VERSION` 0.1.0, `CURRENT_PROJECT_VERSION` 1 | `project.yml` |
| Motion permission text | `NSMotionUsageDescription` set | `project.yml` → Info.plist |
| Privacy manifest | `PrivacyInfo.xcprivacy`: no tracking, no collected data, UserDefaults reason `CA92.1` | `App/Resources/` |
| App icon | 1024×1024, opaque (no alpha channel, fixed in this change) | `scripts/make-icon.swift` |
| Languages | English, 繁體中文 (`zh-Hant`), every UI string translated | `Localizable.xcstrings` |
| Third-party SDKs | none; network only for YouTube embeds (`youtube-nocookie.com`) | |
| Release build for a device | built in CI on every PR (unsigned) | `.github/workflows/ci.yml` |
| Export compliance | `ITSAppUsesNonExemptEncryption: false` (Apple's HTTPS only) | `project.yml` |
| Privacy policy URL, support URL | `site/`, published by GitHub Pages (`.github/workflows/pages.yml`); linked from About too | step 4 |
| Name, subtitle, description, keywords, review notes (EN, 繁中) | `fastlane/metadata/`, length limits checked in CI | step 4 |
| Screenshots (6.9", EN and 繁中) | `make screenshots` → `build/screenshots/` | step 4 |
| Archive and upload | `make archive TEAM=…`, `make upload TEAM=…`, `make bump` | step 5 |
| Signing team | **not set**: add yours (step 3) | `project.yml` |

`AppTests/AppBundleTests.swift` checks the bundle ID, version format, motion usage text, privacy
manifest, icon (name, size, no alpha channel) and translations on every CI run, so they can't
quietly break. It does not check what only App Store Connect sees, such as screenshots or metadata.

## 2. Join the Apple Developer Program

Uploading to TestFlight or the App Store needs a paid membership:
[developer.apple.com/programs](https://developer.apple.com/programs/) (US$99 a year).

- **Individual**: quickest. The seller name on the App Store is your own legal name.
- **Organization**: the seller name is the organization's. It needs a
  [D-U-N-S number](https://developer.apple.com/support/D-U-N-S/) and someone who can sign for the
  organization. Verification can take a week or two. Nonprofits and schools may qualify for a
  [fee waiver](https://developer.apple.com/support/membership-fee-waiver/).

Then invite the other people under **Users and Access** in
[App Store Connect](https://appstoreconnect.apple.com): *Admin* or *App Manager* for whoever
uploads builds and submits, *Developer* for people who only build.

Without a membership, a free Apple ID can still put the app on **your own** iPhone from Xcode (the
install expires after 7 days). That is enough for the device smoke test, but not for TestFlight:
`make device` does it in one step and can refresh the 7 days by itself ([install-on-iphone.md](install-on-iphone.md)).

## 3. Signing

1. In [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list),
   register the App ID `app.sbcoach.SBCoach`. It needs no capabilities: SBCoach uses no push
   notifications (reminders are local), no iCloud, no HealthKit. If someone else already uses the ID,
   change `bundleIdPrefix` and `PRODUCT_BUNDLE_IDENTIFIER` in `project.yml`, and the expected value
   in `AppBundleTests`.
2. Add your team to `project.yml`, so every `make project` keeps it:

   ```yaml
   settings:
     base:
       DEVELOPMENT_TEAM: ABCDE12345   # Membership details → Team ID
       CODE_SIGN_STYLE: Automatic
   ```

3. `make open`, choose a real iPhone and Run. With automatic signing, Xcode creates the
   certificate and profiles. On the phone, turn on **Settings → Privacy & Security → Developer Mode**
   the first time.

## 4. Create the app in App Store Connect

**Apps → + → New App**: platform iOS, name (must be unique on the store; "SBCoach" may be taken,
so have a second choice), primary language, the bundle ID you registered in step 3
(`app.sbcoach.SBCoach` unless you had to change it), and a SKU (any
internal ID, e.g. `sbcoach-ios`).

Then fill in:

- **App Privacy**: SBCoach collects nothing. Sensor data, attempts and CSV files stay on the device
  and are shared only when the rider chooses to. Answer **Data Not Collected**. YouTube playback is
  inside an embedded player that the rider starts. Mention it in the privacy policy.
- **Privacy policy URL** (required for every app) and **support URL**: a GitHub Pages site or a
  page in this repo is enough. Keep the policy in line with `PrivacyInfo.xcprivacy`.
- **Category**: Sports (secondary: Health & Fitness).
- **Age rating** questionnaire: no objectionable content. Answer honestly about the unrestricted
  web access: the YouTube player can link out to YouTube.
- **Description, keywords, promotional text**, in English and Traditional Chinese (the app ships
  both). The lesson summaries in `lessons.json` are a good start.
- **Screenshots**: Apple requires them for the largest iPhone size it lists (6.9" today); smaller
  sizes are scaled from those. The UI tests already save screenshots (`screenshot(...)` in
  `UITests/`). Run them on the largest iPhone simulator, then export the screenshots from the
  result bundle `make ui-test` writes:

  ```sh
  make ui-test SIM="iPhone 17 Pro Max"   # any current Pro Max; writes build/UITests.xcresult
  xcrun xcresulttool export attachments --path build/UITests.xcresult --output-path build/screenshots
  ```

- **App Review information**: a contact, and notes such as: *"No login. The app reads the motion
  sensors while the rider stands or rides on a skateboard. To try it without riding, open Settings →
  Sensor check and tilt the phone left and right. Lessons A0 and A1 need no equipment."* Reviewers
  test on a desk, so say how to see the main features without a skateboard.

## 5. Upload a build

**Check the Xcode version first.** Apple requires a recent SDK for uploads and raises the minimum
every spring ([upcoming requirements](https://developer.apple.com/news/upcoming-requirements/)).
CI builds with Xcode 16. An App Store upload may need a newer Xcode (in 2026, Xcode 26 / the iOS 26
SDK). If so, archive with that Xcode and fix any new warnings first.

Before each upload, increase `CURRENT_PROJECT_VERSION` in `project.yml`: every build of a version
needs a higher build number. Change `MARKETING_VERSION` for each release on the store.

**From Xcode** (simplest):

1. `make open`, select **Any iOS Device (arm64)**.
2. **Product → Archive**. The Organizer opens when it is done.
3. **Distribute App → App Store Connect → Upload**. Keep the defaults (automatic signing, upload
   symbols).

**From the command line** (also the base for CI uploads):

```sh
make project
xcodebuild archive -project SBCoach.xcodeproj -scheme SBCoach -configuration Release \
  -destination "generic/platform=iOS" -archivePath build/SBCoach.xcarchive -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath build/SBCoach.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
```

with an `ExportOptions.plist` such as:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>ABCDE12345</string>
</dict>
</plist>
```

**Export compliance.** Every build asks whether the app uses encryption. SBCoach uses only Apple's
HTTPS (for YouTube), which is exempt. To skip the question on every build, add
`ITSAppUsesNonExemptEncryption: false` under `info.properties` in `project.yml`. It is set: if the
app ever adds its own encryption, revisit it.

The build appears in App Store Connect after processing, usually within 5–30 minutes. If processing
fails, Apple emails the reason (for example ITMS-90717, an icon with an alpha channel).

## 6. TestFlight

- **Internal testing**: up to 100 people who are users of your App Store Connect team. No review;
  builds are available as soon as processing finishes.
- **External testing**: up to 10,000 people by email or a public link. The first build of each
  version goes through a short **Beta App Review**. Add a beta description and a feedback email.

Run the beta from [testflight-checklist.md](testflight-checklist.md) §2–3: 3–5 riders, both board
types, board and pocket mounts, CSVs shared from History.

## 7. Submit for review and release

1. In the app's version page, choose the processed build and fill in "What's New".
2. **Add for Review → Submit**. Most reviews finish within a day or two.
3. Release: manually, automatically once approved, or as a **phased release** over 7 days (it can be
   paused if something goes wrong).

Common reasons for rejection, and how SBCoach handles them:

| Guideline | Risk for SBCoach | Already done |
|---|---|---|
| 1.4.1 Physical harm | an app that coaches skateboarding | safety notice must be accepted in onboarding; lessons start on grass or carpet |
| 2.1 App completeness | reviewers can't ride | review notes (step 4) point to the Sensor check and the no-equipment lessons |
| 4.2 Minimum functionality | "just videos" | on-device scoring, calibration, history, offline lessons |
| 5.1.1 Data collection | motion data | nothing leaves the device; motion usage text and privacy manifest are in place |
| 2.3 Accurate metadata | screenshots must show the real app | use the UI-test screenshots |

## 8. Optional: upload from CI

When releases become routine, the archive step above can run in GitHub Actions:

1. Create an **App Store Connect API key** (Users and Access → Integrations → App Store Connect API,
   role *App Manager*). Save the Issuer ID, Key ID and the `.p8` file (it can be downloaded once).
2. Store them as repository secrets (`ASC_ISSUER_ID`, `ASC_KEY_ID`, `ASC_KEY_P8`).
3. Add a workflow on tags `v*` that writes the key to a file and runs the archive/export commands
   with `-allowProvisioningUpdates -authenticationKeyPath key.p8 -authenticationKeyID $ASC_KEY_ID
   -authenticationKeyIssuerID $ASC_ISSUER_ID`. Xcode then signs in the cloud, with no certificates
   stored in the repo. Set the build number from the run, e.g. `CURRENT_PROJECT_VERSION=${{ github.run_number }}`.

[Xcode Cloud](https://developer.apple.com/xcode-cloud/) does the same without managing keys, with
some free compute hours included in the membership. [fastlane](https://fastlane.tools) is an
alternative if the team wants scripted metadata and screenshots as well.

## 9. What CI checks on every PR

| Job | What it runs | Catches |
|---|---|---|
| Core build, tests & CLI (Linux) | `swift build -c release`, `swift test`, `scripts/test-cli.sh` | logic regressions; platform-only code leaking into SBCoachKit |
| iOS build & unit tests | `swift test` (macOS), CLI smoke test, **Release build for a device**, `SBCoachTests` on a Simulator | Release-only or device-only build errors; app-layer bugs (storage, CSV files, live recording); App Store bundle requirements; missing translations |
| iOS UI tests | `SBCoachUITests` on a Simulator, one retry for a failed test | broken screens and flows (onboarding, lessons, practice, history) |

Run the same locally with `make ci` (all but the UI tests) and `make ui-test`.

| Suite | Kind | Where |
|---|---|---|
| SBCoachKit unit tests | unit | `Packages/SBCoachKit/Tests/SBCoachKitTests/` |
| `PipelineIntegrationTests` | integration: synthetic sensors → CSV → analysis → score, every drill × board × mount; the whole unlock path | same folder |
| `scripts/test-cli.sh` | integration: the `sbcoach-analyze` tool, verdicts and exit codes | `scripts/` |
| `SBCoachTests` | unit + integration in the app: the attempt store, session files, live `RideSession`, Simulator scripts, bundle checks | `AppTests/` |
| `SBCoachUITests` | UI / end-to-end in the Simulator | `UITests/` |
| Release build | build | CI `ios-build` job, `make build-release` |
