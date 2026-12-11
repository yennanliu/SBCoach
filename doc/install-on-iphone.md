# Install SBCoach on your own iPhone

How to put a development build of SBCoach on an iPhone connected to your Mac, with a free Apple ID,
and how to keep it working past the 7 days a free install lasts. 繁中版：
[device-and-app-store-zh-tw.md §1](device-and-app-store-zh-tw.md#一在自己的-iphone-上測試).
TestFlight and the App Store are in [ios-onboarding.md](ios-onboarding.md).

## One step

```sh
make device
```

or double-click `scripts/install-iphone.command` in Finder. Both run `scripts/install-iphone.sh`,
which:

1. reads your **Team ID** from the Apple ID signed in to Xcode;
2. finds the **iPhone** (and asks which one if there are several);
3. **pairs** with it if needed, and waits while you tap *Trust* on the phone;
4. checks **Developer Mode**, and waits while you turn it on;
5. builds a Debug build, **signs** it with a freshly fetched profile, **installs** it and **opens** it;
6. the first time, waits while you **trust your Apple ID** on the phone, then opens the app.

The steps marked "waits" are the ones Apple only lets you do on the phone; the script prints what to
tap. It saves the team, iPhone and bundle ID in `~/.config/sbcoach/device.env`, so later runs ask
nothing (`--forget` clears it). `TEAM=`, `DEVICE=` and `BUNDLE_ID=` in the environment override the
saved values.

## Before the first run

| What | How |
|---|---|
| Xcode | Mac App Store. Open it once so it installs its components |
| XcodeGen | `brew install xcodegen` |
| Apple ID in Xcode | Xcode → Settings → Accounts → **+** → Apple ID. A free one is enough; it shows as "(Personal Team)". The script opens Xcode for you if no account is there |
| iPhone | iOS 17 or later, and a USB cable that carries data |

On iOS 15 or 16 the command-line install (`devicectl`) doesn't work: use Xcode's Run button instead,
as in [device-and-app-store-zh-tw.md §1.4](device-and-app-store-zh-tw.md#14-第一次設定每台-mac每支手機做一次).

## What you do on the iPhone, the first time

The script stops and tells you when each one is needed.

1. **Trust This Computer?** Unlock the phone, tap **Trust**, enter the passcode.
2. **Developer Mode**: Settings → Privacy & Security → **Developer Mode** → On → Restart. After the
   restart, unlock and tap **Turn On**. The item appears only after the phone has been paired with a
   Mac (step 1); if it's still missing, unplug the phone, plug it back in and reopen Settings.
3. **Trust the developer**: Settings → General → **VPN & Device Management** → your Apple ID →
   **Trust**. Until then the app is installed but iOS refuses to open it ("Untrusted Developer").

## The 7-day limit

With a free Apple ID the signing profile lasts **7 days**; after that the app no longer opens. Your
data in the app isn't lost: reinstalling keeps it.

- **By hand**: run `make device` (or double-click the `.command` file) again at any time. The script
  fetches a new profile every time, so the 7 days start over. The end prints the new expiry date.
- **Automatically**: `scripts/install-iphone.sh --auto-refresh on` adds a job to your Mac
  (`~/Library/LaunchAgents/app.sbcoach.refresh-iphone.plist`) that runs every day at 10:00 and at
  login. When 2 days or less are left and the iPhone is in reach (USB, or the same Wi-Fi after a
  first USB install), it reinstalls. Otherwise it does nothing and tries again the next day. Log:
  `~/Library/Logs/sbcoach-refresh-iphone.log`. Turn it off with `--auto-refresh off`.
  The job runs the checkout you turned it on from, so turn it on from your main checkout, not from a
  worktree you will delete.

A paid Apple Developer Program membership makes profiles last a year.

## Bundle ID

A bundle ID belongs to one team, and `app.sbcoach.SBCoach` is usually already registered by someone
else, so a free Apple ID can't sign with it. The script uses `app.sbcoach.SBCoach.<your team ID>` instead, which only you can have. To use another
ID, run once with `BUNDLE_ID=...`; it is saved. Changing it later installs a second copy of the app,
with its own data. Never commit a personal ID to `project.yml`.

## When it goes wrong

| Message | Fix |
|---|---|
| `Xcode isn't signed in to an Apple ID` | Add one in Xcode → Settings → Accounts, run again |
| `Pairing didn't go through` | The phone was locked or Trust wasn't tapped: unlock, run again |
| `can't reach the iPhone` | Unlock it, plug it in, run again |
| `Failed to register bundle identifier` | The ID is taken: `BUNDLE_ID=app.sbcoach.SBCoach.yourname make device` |
| `maximum number of apps` | A free Apple ID can have 3 of its own apps on a phone and register 10 App IDs a week: delete one you installed from Xcode, or wait |
| `needs iOS 17 or later` | Use Xcode's Run button for that phone |
| App icon is there but it won't open after a week | The 7 days ran out: run `make device` again |
