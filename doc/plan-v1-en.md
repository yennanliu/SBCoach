# SBCoach — V1 Plan (English)

> How we build V1: a simple, fully offline iOS app, based on the [design doc](./design-doc-en.md) and the decisions below.

| | |
|---|---|
| Status | Plan v1.0 |
| Date | 2026-12-07 |
| Other language | [繁體中文版](./plan-v1-zh-tw.md) |

---

## 1. Decisions (answers to the design doc's open questions)

| # | Question | Decision | Effect on V1 |
|---|---|---|---|
| 1 | Board type | Support **both surfskate and regular skateboard** | User picks a board type. Each board type has its own **thresholds** (see §4) |
| 2 | Phone mount location | **Under the deck, centered between the trucks**, in a slim hard case. **Pocket mode** is the fallback | See §3 for why |
| 3 | Apple Watch | **Not supported** | iPhone only |
| 4 | Course content | Use **curated YouTube videos** plus our own short text steps | Lessons link to or embed YouTube videos (see §5) |
| 5 | LLM / backend | **None in V1. Fully offline** | All analysis is rule-based on the device. No accounts, no server |

### V1 scope at a glance

| In V1 | Not in V1 (backlog) |
|---|---|
| Lessons A0–A6 (skateboard basics) and B1–B6 (snowboard drills) | Video pose analysis (B1, B7 and B8 posture checks) |
| YouTube demo videos for each lesson | LLM coach, backend, accounts |
| IMU capture: board mount and pocket mode | Apple Watch |
| Calibration, edge state machine, detection of edge change, C-turn and S-turn | Custom ML model |
| Real-time voice and sound cues | Cloud sync, social features |
| Results after each run: score, roll chart, turn path, one thing to fix | Android |
| Local history and progress (SwiftData), CSV export | |

---

## 2. Target user flow (V1)

```mermaid
flowchart LR
    A[First launch] --> B[Profile setup<br/>stance · board type · mount mode]
    B --> C[Safety checklist A0]
    C --> D[Lesson list]
    D --> E[Lesson page<br/>text steps + YouTube video]
    E --> F[Practice<br/>calibrate 3 s → ride]
    F --> G[Results<br/>score · chart · one thing to fix]
    G -->|pass 2 of 3| H[Next lesson unlocked]
    G -->|retry| F
    H --> D
```

---

## 3. Phone mount decision (Question 2)

The deck is a rigid body, so its roll angle is the same wherever the phone sits on it. The choice is about safety and comfort, not signal quality.

| Option | Pros | Cons |
|---|---|---|
| Top of the deck | Easy to attach | Gets stepped on. Changes the feel under your feet. High chance of damage |
| **Under the deck, between the trucks** ✅ | Feet never touch it. Rigid. The phone lies flat, so its axes line up with the deck | Less ground clearance. Low surfskates need a slim mount |
| Pocket (fallback) | Zero risk, zero setup | Measures the body, not the board. Edge angle is only approximate |

**Decision:** Recommend the **under-deck mount** for scoring and offer **pocket mode** for beginners (lessons A2–A4).

- Use a slim hard case with a strap or Velcro mount. The app tells the user to check ground clearance first.
- Calibration finds the axes automatically. While the user stands still for 3 s the app reads gravity, then asks them to rock gently heel and toe. The axis that moves most is the roll axis. So the phone can sit face up or face down, in either direction.
- In pocket mode, thresholds are scaled down and results are labeled "approximate".

---

## 4. Board profiles (Question 1)

A surfskate tilts and turns more than a regular skateboard with standard trucks. Each board type has its own threshold set. The numbers below are **starting values** that we will tune with real recordings in M3.

| Parameter | Surfskate | Regular skateboard | Pocket mode (multiplier) |
|---|---|---|---|
| Edge enter threshold θ_in | 6° | 4° | × 0.8 |
| Edge exit threshold θ_out | 3° | 2° | × 0.8 |
| Target peak edge angle (B5/B6) | ≥ 12° | ≥ 8° | × 0.8 |
| Edge change transition window | 0.2–0.8 s | 0.2–1.0 s | same |
| Minimum heading change for a C-turn | 90° | 60° | same |
| Min. state duration (debounce) | 150 ms | 150 ms | 200 ms |

- Store the profiles as a bundled `BoardProfiles.json` file, so we can tune them without code changes.
- Later we can adapt them per user. The target is set at 80 % of the user's own best peak angle, kept within safe bounds.

---

## 5. Course content plan (Question 4)

### 5.1 Approach
- Each lesson = **our own short text steps** (works offline) + **1–3 curated YouTube videos** (needs a network connection).
- We **embed with the official YouTube player** (privacy-enhanced embed mode, `youtube-nocookie.com`, in a `WKWebView`) or open the YouTube app. **We never download or re-host videos.** This respects creators and the YouTube Terms of Service.
- When the phone is offline, the lesson still works: show the text steps and an "available when online" placeholder for the video.
- Show the channel name on every video (attribution).

### 5.2 Curation workflow
1. For each lesson, search YouTube with the keywords below.
2. Pick videos that are **short (< 10 min)**, **clear for beginners**, **from an established channel**, and **still public**.
3. Record each video in `lessons.json` with `videoId`, `startSec` (jump to the relevant part), the channel name, and the date we checked it.
4. Re-check before each release. Dead links fall back to the text steps.

| Lesson | Search keywords (EN / 中文) |
|---|---|
| A0 Safety | "how to fall skateboarding beginner" / 滑板 跌倒 技巧 |
| A1 Stance | "regular or goofy stance test" / 滑板 站姿 regular goofy |
| A2–A4 Balance, push, stop | "skateboard beginner push and stop" / 滑板 新手 蹬地 煞車 |
| A5 Lean turns | "skateboard carving lean turn beginner" / 滑板 壓板 轉彎 |
| A6 Kick turn | "kick turn tutorial" / 滑板 kick turn 教學 |
| B1–B3 Snowboard stance and edges | "surfskate snowboard training heel toe edge" / 陸沖板 練 單板 前刃 後刃 |
| B4 Edge change | "snowboard edge change drill skateboard" / 單板 換刃 陸上 練習 |
| B5 C-turn | "snowboard C turn surfskate" / 單板 C 字轉 |
| B6 S-turn | "snowboard linked turns surfskate dryland" / 單板 S 彎 連續轉彎 陸上訓練 |

Candidate channels to check first: beginner skateboard tutorial channels (e.g. Braille Skateboarding), surfskate brands' tutorial channels (e.g. Carver), and snowboard instruction channels that cover dry-land training (e.g. Snowboard Addiction, Snowboard Pro Camp). Verify that each video still exists and fits before adding it.

### 5.3 Lesson data format

```json
{
  "id": "B4",
  "track": "snowboard",
  "title": { "en": "Edge change", "zh-TW": "換刃" },
  "steps": { "en": ["..."], "zh-TW": ["..."] },
  "commonMistakes": { "en": ["..."], "zh-TW": ["..."] },
  "videos": [
    { "youtubeId": "XXXXXXXXXXX", "startSec": 30, "channel": "...", "checkedAt": "2026-12-15" }
  ],
  "drill": { "type": "edgeChange", "reps": 6, "passRule": "2of3" },
  "recommendedMount": ["board", "pocket"]
}
```

The app is bilingual (EN / zh-TW) from day 1, using String Catalogs for the UI and `lessons.json` for content.

---

## 6. Technical setup

| Item | Choice |
|---|---|
| Min iOS | 17.0 |
| UI | SwiftUI + Swift Charts |
| Sensors | CoreMotion `deviceMotion` @ 100 Hz |
| Audio feedback | AVSpeechSynthesizer + short system sounds. Keep cues under 2 s |
| Storage | SwiftData (profile, sessions, metrics). Raw samples go to files (CSV) |
| Video | `WKWebView` YouTube embed |
| Dependencies | **None** (Apple frameworks only) |
| Network | Only for YouTube playback |
| Background | Keep the screen awake during a session (`isIdleTimerDisabled`). No background mode in V1 |

### Project structure

```
SBCoach/
├── App/                    # App entry, navigation
├── Features/
│   ├── Onboarding/         # stance, board type, mount mode
│   ├── Lessons/            # list, detail, YouTube player view
│   ├── Practice/           # calibration, live session, voice cues
│   ├── Results/            # score, roll chart, heading path
│   └── History/
├── Core/
│   ├── Motion/             # MotionRecorder, Calibration, AxisDetector
│   ├── Analysis/           # Filters, EdgeStateMachine, TurnDetector, Scorer
│   └── Models/             # SwiftData models
├── Resources/
│   ├── lessons.json
│   ├── BoardProfiles.json
│   └── Localizable.xcstrings
└── Tests/
    ├── AnalysisTests/      # synthetic + recorded CSV fixtures
    └── Fixtures/*.csv
```

---

## 7. Milestones and tasks

Estimates assume 1 developer working part-time.

### M0 — Project setup (2–3 days)
- [ ] Xcode project, folder structure, SwiftData container
- [ ] String Catalog with EN + zh-TW
- [ ] CI-free local test target running

### M1 — Lessons and content (1–1.5 weeks)
- [ ] `lessons.json` with A0–A6 and B1–B6 (text in both languages)
- [ ] Curate YouTube videos (§5.2). At least 1 video per lesson
- [ ] Lesson list with lock/unlock state, lesson detail, YouTube embed, offline placeholder
- [ ] Onboarding: stance, board type, mount mode
- **Done when:** a user can browse every lesson in both languages and watch the videos

### M2 — Motion capture (1–1.5 weeks)
- [ ] `MotionRecorder` (100 Hz) with a ring buffer and CSV export (share sheet)
- [ ] Calibration screen: stand still 3 s, then rock heel/toe, then detect the axis and sign
- [ ] Debug screen: live roll gauge, yaw rate, heading
- [ ] **Record real sessions** on both a surfskate and a regular board, in board and pocket mode (≥ 10 runs each)
- **Done when:** the recorded CSVs clearly show heel and toe edges as roll swings

### M3 — Analysis engine (2 weeks)
- [ ] Low-pass filter, `EdgeStateMachine` with hysteresis and debounce
- [ ] Detectors: static rocking (B2), single-edge hold (B3), edge change (B4), C-turn (B5), S-turn (B6), lean-turn checks (A2–A5)
- [ ] Load `BoardProfiles.json` and **tune thresholds against the M2 recordings**
- [ ] Unit tests: synthetic signals (sine waves for S-turns, steps for edge changes) and recorded fixtures
- **Done when:** on recorded runs, ≥ 90 % of edge changes and turns are detected, with < 10 % false alarms

### M4 — Practice and feedback (1.5 weeks)
- [ ] Live session: countdown, voice cues ("edge change", "more toe", "bend knees") and a tick sound on each edge change
- [ ] Results: 0–100 score, roll-over-time chart colored by edge, heading path (S-curve), one thing to fix
- [ ] Pass rule (2 of 3 passes) unlocks the next lesson
- [ ] History list with a per-drill best-score trend
- **Done when:** the full loop works on a real board: lesson → ride → results → unlock

### M5 — Polish and TestFlight (1 week)
- [ ] Safety screens and disclaimer, mount and clearance guide with photos
- [ ] Accessibility (Dynamic Type, VoiceOver labels), dark mode
- [ ] App icon, privacy text ("all data stays on your device")
- [ ] TestFlight with 3–5 riders. Collect their feedback and CSVs
- **Done when:** testers complete A0 → B6 without help

**Total: about 7–9 weeks part-time.**

```mermaid
gantt
    dateFormat  YYYY-MM-DD
    title SBCoach V1 (part-time estimate)
    section Build
    M0 Setup            :m0, 2026-12-14, 3d
    M1 Lessons & content:m1, after m0, 9d
    M2 Motion capture   :m2, after m1, 9d
    M3 Analysis engine  :m3, after m2, 14d
    M4 Practice & feedback:m4, after m3, 10d
    M5 Polish & TestFlight:m5, after m4, 7d
```

---

## 8. Testing strategy

| Level | What | How |
|---|---|---|
| Unit | Filters, state machine, detectors, scorer | Synthetic signals with known answers |
| Regression | Detection accuracy | Recorded CSV fixtures labeled by hand (edge-change timestamps), run on every build |
| Field | Real-world feel | The developer rides weekly on both board types. Compare the app's count with a video of the same run |
| Beta | Usability | TestFlight with 3–5 users, surfskate and regular board both covered |

Labeling tip: film each recorded run on a second phone and write down the edge-change times. This gives us ground truth for tuning, and the data can feed a future ML model.

---

## 9. V1 definition of done

- [ ] Works fully offline except YouTube playback
- [ ] Both board types and both mount modes are supported, with separate thresholds
- [ ] Lessons A0–A6 and B1–B6 are available in EN and zh-TW, each with ≥ 1 curated video
- [ ] Edge change, C-turn and S-turn are detected with ≥ 90 % accuracy on the test fixtures
- [ ] Voice cues and a results screen with one thing to fix
- [ ] No third-party SDKs, no data leaves the device
- [ ] TestFlight build tested by ≥ 3 riders

---

## 10. Risks (V1-specific)

| Risk | Mitigation |
|---|---|
| A YouTube video gets removed or set to private | Text steps always work. Re-check before each release. Keep 2 candidate videos per lesson |
| Regular-board signal too small (stiff trucks) | Lower thresholds per profile. Suggest loosening the trucks in the setup guide |
| Under-deck mount hits the ground | Clearance check in onboarding. Pocket mode as default for beginners |
| Voice cues come too late | Cue only on simple events (edge change). Keep detailed feedback for the results screen |
| Threshold tuning from one rider is biased | Collect beta testers' CSVs (opt-in export) before finalizing the values |

---

## 11. After V1 (backlog)

1. **V2 — Video posture:** Vision body pose for knee bend, hip height and shoulder lead (B1, B7, B8).
2. **V2 — Adaptive thresholds** from each user's history.
3. **V3 — Optional AI coach:** an LLM summary from metrics through a small backend proxy, opt-in.
4. **Later — Custom Core ML classifier** trained on labeled sessions from V1 and V2.
