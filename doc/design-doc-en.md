# SBCoach — Design Doc (English)

> Learn skateboard basics, then use the skateboard to train snowboard fundamentals (edge change, C-turn, S-turn), with an iPhone as the coach.

| | |
|---|---|
| Status | Draft v0.1 |
| Date | 2026-12-07 |
| Platform | iOS 15+ (SwiftUI), iPhone 6s and newer |
| Other language | [繁體中文版](./design-doc-zh-tw.md) |

---

## 0. TL;DR

- **What:** A small iOS app with (1) a step-by-step skateboard curriculum, (2) a "snowboard-on-skateboard" drill track, and (3) phone-based feedback on your movement.
- **How the phone helps:** The best signal is the phone's **motion sensors (IMU)**, not GPS. A phone mounted on the board measures **board roll = edge angle** and **yaw rate = turning**, which is exactly what heel/toe edges, edge changes, C-turns and S-turns are made of. Video + body-pose estimation is a second layer for posture (knee bend, shoulder rotation).
- **Do we need AI?** Mostly **no**. Start with **rule-based signal processing** (filters, thresholds, a small state machine). Use Apple's **built-in on-device pose model (Vision)** for video — no training needed. An **LLM API is optional**, only for turning computed numbers into friendly coaching text. Train a custom model only later, if you have labeled data.

---

## 1. Goals, Non-goals, Users

### Goals
1. Teach skateboard basics safely to a beginner (stance, push, glide, stop, basic carving).
2. Teach snowboard fundamentals on a skateboard / surfskate: heel-side & toe-side edges, **edge change (換刃)**, **C-turn**, **S-turn (linked turns)**.
3. Give objective feedback using the iPhone: edge angle, turn rhythm, symmetry, posture.
4. Keep it simple: one developer, a few weeks per milestone, no ML training required for v1.

### Non-goals (v1)
- Tricks (ollie, kickflip, etc.).
- Real-time video coaching on the snow.
- Social features, leaderboards.
- Android.

### Target user
- Adult beginner who wants to prepare for snowboard season (off-season / city training).
- Owns an iPhone, a skateboard or (better) a **surfskate / carving skateboard**.

---

## 2. Why a skateboard can train snowboarding

Snowboard turning is driven by **tilting the board onto an edge** and **shifting weight**. A skateboard with responsive trucks does the same: tilt the deck → the trucks steer → the board turns.

| Snowboard concept | Skateboard equivalent |
|---|---|
| Sideways stance, front foot leads | Same stance (regular = left foot front, goofy = right foot front) |
| Toe-side edge (前刃) | Press toes / lean forward → deck tilts toward toes → turn toward toe side |
| Heel-side edge (後刃) | Press heels / sit back slightly → deck tilts toward heels → turn toward heel side |
| Flat base | Deck level, rolling straight |
| Edge change (換刃) | Roll the deck from heel tilt → flat → toe tilt (or reverse) |
| C-turn | One continuous turn on a single edge, ending across the "slope" |
| S-turn | Linked C-turns with edge changes in between, steady rhythm |
| Up-unweight / down-weight | Rise slightly through the edge change, sink (bend knees) through the turn |
| Look where you go, lead with shoulders | Same |

**Equipment recommendation:** a **surfskate** or a carving board with loose/spring trucks gives a much more snowboard-like feel than a stiff street board. Wider deck = easier.

**Key differences to warn the user about:**
- Wheels grip; snowboards skid. Skidded turns can't be practiced the same way.
- Feet are not strapped in.
- You must push on a skateboard; on a snowboard gravity does the work. Use a **very gentle slope** or push-then-carve.
- Falling on asphalt hurts more than snow → **helmet, wrist guards, knee pads**.

---

## 3. Curriculum

Each lesson = **Goal → Steps → Common mistakes → Pass criteria**. Pass criteria are measurable by the phone where possible.

### Part A — Skateboard basics

| # | Lesson | Goal | Pass criteria (phone-checkable) |
|---|---|---|---|
| A0 | Safety & gear | Helmet, pads, flat empty area, how to fall (roll, don't catch with straight arms) | Checklist completed |
| A1 | Find your stance | Regular vs goofy (push test / "which foot kicks a ball") | Stance saved in profile |
| A2 | Standing balance | Stand on the board on grass/carpet, knees bent, feet over the bolts | Board roll stays within ±3° for 20 s |
| A3 | Push & glide | Push with back foot, put it on the board, glide straight | Glide ≥ 3 s with roll within ±5° |
| A4 | Stopping | Foot brake (drag back foot), or step off safely | Speed drops to 0 without a big roll spike |
| A5 | Gentle lean turns | Lean on toes → turn; lean on heels → turn | Toe roll ≥ +8° and heel roll ≤ −8° each held ≥ 1 s |
| A6 | Kick turn (optional) | Lift front wheels and pivot | Yaw change ≥ 45° in < 1 s |

### Part B — Snowboard on a skateboard

| # | Drill | What it trains | How to do it | Pass criteria |
|---|---|---|---|---|
| B1 | Snowboard stance | Body position | Feet slightly wider, knees bent, hands relaxed in front, eyes forward | Video: knee angle < 160° (if using video) |
| B2 | Static edge rocking | Feel heel/toe edges | On grass/carpet, rock slowly heel ↔ toe | 10 alternations, peak \|roll\| ≥ 8° both sides |
| B3 | Single-edge glide (traverse) | Holding one edge | Glide while keeping a gentle heel (then toe) edge | Same-sign roll held ≥ 3 s |
| B4 | **Edge change (換刃)** | Smooth transition | Heel edge → pass through flat → toe edge, rising slightly in the middle | Transition (flat phase) 0.2–0.8 s, no wobble (≤ 1 sign flip) |
| B5 | **C-turn** | Complete turn on one edge | Start straight, roll onto an edge, keep it, finish with heading changed ~90–180° | Heading change ≥ 90° on one edge without edge loss |
| B6 | **S-turn** | Linked turns, rhythm | Heel turn → edge change → toe turn → edge change … | ≥ 4 linked turns, turn duration CV ≤ 25%, heel/toe peak angle ratio 0.7–1.3 |
| B7 | Up-down movement | Unweighting | Stand taller during edge change, sink during the turn | Video: hip height oscillates in phase with turns |
| B8 | Upper body | Lead with shoulders, quiet hands | Point front shoulder / look toward the next turn | Video: shoulder line rotates before board heading |

**Progression rule:** unlock the next drill when the pass criteria are met in 2 of 3 attempts.

---

## 4. How the smartphone helps — capture options

### 4.1 Sensors available on iPhone

| Source | iOS API | What it gives | Fit for this app |
|---|---|---|---|
| IMU (accelerometer + gyroscope + fused attitude) | `CoreMotion` → `CMMotionManager.deviceMotion` (up to 100 Hz) | Roll / pitch / yaw, rotation rate, user acceleration | ★★★ Best: edges and turns directly |
| Camera video | `AVFoundation` + `Vision` (`VNDetectHumanBodyPoseRequest`, 3D pose on iOS 17+) | Body joints per frame | ★★ Posture feedback |
| GPS | `CoreLocation` | Position (3–10 m error), speed | ★ Too coarse for turns in a parking lot; OK for session distance/speed |
| Apple Watch (optional) | `CoreMotion` on watchOS | Wrist motion | Optional later |

### 4.2 Capture modes

**Mode A — Phone on the board (recommended for MVP)**
- Phone in a sturdy case, fixed to the deck (top near the center, or a bottom mount between trucks).
- **Roll axis of the phone = edge angle of the board.** Yaw rate = how fast the board is turning.
- Pros: cleanest signal, real-time, no second person needed.
- Cons: risk to the phone → use a padded mount; must calibrate orientation.

**Mode B — Phone on the body (pocket / armband / chest)**
- Measures body lean and rotation; noisier than the board but still useful for rhythm and turn detection.
- Pros: easy and safe. Cons: body ≠ board; edge angle is approximate.

**Mode C — Video (tripod or friend filming)**
- Record 10–30 s clips, analyze after the run.
- On-device pose → knee bend, hip height, shoulder rotation, head direction.
- Pros: posture feedback that the IMU cannot give. Cons: needs a setup, lighting, framing; not real-time.

**About "moving trace":** GPS is not precise enough to draw a turn shape in a small area. Instead, draw the trace from the IMU: integrate yaw (heading) over time, and assume a rough constant speed → you get a good-looking **turn-shape path** (S-curve) for a few tens of seconds. Absolute position drifts, but the shape (the thing we care about) is reliable.

**Recommendation:** MVP = Mode A (board) with Mode B fallback. V2 adds Mode C (video).

---

## 5. Analysis: rule-based vs on-device AI vs LLM API

### 5.1 Comparison

| Option | What it is | Pros | Cons | Use it for |
|---|---|---|---|---|
| **Rule-based code** | Filters, thresholds, state machine on sensor data | Simple, explainable, free, offline, real-time, easy to debug | Thresholds need tuning; limited to things you can define | **Edges, edge change, C/S-turn detection and scoring (v1)** |
| **On-device ML (built-in)** | Apple Vision body pose (pretrained) | No training, offline, private, fast | 2D pose is noisy when the person is small/far | **Posture metrics from video (v2)** |
| **On-device ML (custom)** | Core ML model trained with Create ML (activity classifier) | Can learn fuzzy patterns ("good vs sloppy turn") | Needs hundreds of labeled samples; harder to debug | Later, only if rules aren't enough |
| **LLM API (cloud)** | Send structured metrics (and maybe a few keyframes) to a model like Claude | Natural, personalized coaching text; can explain "why" | Cost, latency, needs network, privacy, can be wrong if given raw data | **Optional: post-session summary & tips (v3)** |

### 5.2 Decision

1. **Measuring the movement → rule-based code.** Edge angle and turning are physical quantities the IMU measures directly. No AI needed.
2. **Posture from video → Apple Vision pose + rules on joint angles.** This *is* on-device AI, but it's pretrained and free to use.
3. **Explaining the result → (optional) LLM.** Send **numbers, not video**: e.g. `{edgeChangeTime: 1.2s, heelPeak: 6°, toePeak: 14°, kneeAngleAvg: 168°}` → the LLM writes "Your heel-side turns are shallow; bend your knees more and sit back…". Keep the API key on a small backend proxy, never in the app.
4. **Custom ML → only after collecting labeled sessions** (the app can save raw data for this from day 1).

> Rule of thumb: **sensors + rules for facts, pretrained pose for body, LLM for words.**

---

## 6. Algorithms (v1, rule-based)

### 6.1 Signal pipeline

```
CoreMotion deviceMotion @ 100 Hz
   → calibrate (zero roll while standing still 3 s, store stance sign)
   → low-pass filter (~5 Hz)
   → roll(t)  = edge angle   (+ toe-side, − heel-side, sign flipped for goofy)
   → yawRate(t), heading(t) = ∫ yawRate dt
   → edge state machine → events → metrics → score + feedback
```

### 6.2 Edge state machine (with hysteresis)

```
states: HEEL, FLAT, TOE
enter TOE  if roll >  +θ_in  (e.g. 6°)
enter HEEL if roll <  −θ_in
return FLAT if |roll| < θ_out (e.g. 3°)
ignore states shorter than 150 ms (debounce)
```

### 6.3 Events and metrics

| Event | Detection | Metrics |
|---|---|---|
| Edge change | HEEL → FLAT → TOE (or reverse) | Transition time (FLAT duration), smoothness (peak \|d roll/dt\|, wobble = extra sign flips) |
| C-turn | One edge held while \|Δheading\| ≥ 90° | Peak edge angle, turn duration, heading change, edge held ratio |
| S-turn | ≥ 3 alternating turns | Rhythm = coefficient of variation of turn durations; symmetry = heel peak / toe peak |
| Wobble / instability | Rapid small roll oscillations in FLAT | Oscillation count per second |

### 6.4 Example (Swift-like pseudocode)

```swift
enum Edge { case heel, flat, toe }

struct EdgeDetector {
    var state: Edge = .flat
    let enter = 6.0, exit = 3.0   // degrees

    mutating func update(rollDeg r: Double) -> Edge {
        switch state {
        case .flat where r >  enter: state = .toe
        case .flat where r < -enter: state = .heel
        case .toe  where r <  exit:  state = .flat
        case .heel where r > -exit:  state = .flat
        default: break
        }
        return state
    }
}
```

### 6.5 Video posture rules (v2)

| Metric | From joints | Good range (start values, tune later) |
|---|---|---|
| Knee bend | angle(hip, knee, ankle) | 120°–155° during turns |
| Hip height change | hip y over time | Rises in edge change, lowers in turn |
| Upper body lead | shoulder line vs. hip line rotation | Shoulders rotate before the board turns |
| Head direction | nose vs. shoulder center | Looking toward the turn exit |
| Arms | wrist distance from torso | Quiet, in front, low variance |

Sync video with IMU by a start "clap" (sharp spike) or a shared timestamp.

### 6.6 Scoring

Each drill → 0–100 score from 2–4 metrics, each mapped linearly from "beginner" to "target" value. Show the **one** most important thing to fix, not ten.

---

## 7. App architecture

```mermaid
flowchart LR
    UI[SwiftUI Views<br/>Lessons · Practice · History] --> Lessons[Lesson Content<br/>JSON + images/video]
    UI --> Session[Practice Session Controller]
    Session --> Motion[Motion Capture<br/>CoreMotion 100 Hz]
    Session --> Camera[Video Capture<br/>AVFoundation]
    Motion --> Engine[Analysis Engine<br/>filters · edge FSM · turn detector]
    Camera --> Pose[Pose Extractor<br/>Vision body pose]
    Pose --> Engine
    Engine --> Feedback[Feedback<br/>voice · haptics · charts]
    Engine --> Store[(JSON file<br/>sessions · metrics · raw data)]
    Store -. optional .-> Coach[Coach Service<br/>backend proxy → LLM API]
    Coach --> UI
```

### Modules

| Module | Responsibility | Key APIs |
|---|---|---|
| Lessons | Curriculum content, unlock progression | SwiftUI, bundled JSON, AVKit for demo clips |
| Capture | Sensor + video recording, calibration | CoreMotion, AVFoundation |
| Analysis | Filtering, edge FSM, turn/event detection, scores | Accelerate (vDSP) optional |
| Pose (v2) | Joint extraction & posture metrics | Vision |
| Feedback | Real-time voice cues, haptics, post-run charts | AVSpeechSynthesizer, Swift Charts |
| Storage | Sessions, metrics, raw samples (for future ML) | JSON file (`AttemptStore`) + CSV files; SwiftData would need iOS 17 |
| Coach (v3) | Natural-language summary | URLSession → own backend → LLM |

### Data model (simplified)

```
UserProfile  { stance: regular|goofy, level, unlockedDrills[] }
Session      { id, date, drillId, captureMode, durationSec, score }
SensorSample { t, roll, pitch, yaw, yawRate, accX, accY, accZ }   // raw, optional
EdgeEvent    { t, from, to, transitionSec }
Turn         { tStart, tEnd, edge, peakAngle, headingChange }
PoseFrame    { t, joints[] }                                       // v2
Feedback     { sessionId, topIssue, tips[], llmSummary? }
```

### Real-time feedback UX
- Phone is on the board → user can't look at it. Use **voice + sounds**: a soft tick on each edge change, short cues ("bend knees", "nice edge change", "more toe").
- After the run: **roll-over-time chart** colored by edge (heel = blue, toe = orange), **heading path** (S-curve), score, and the one top fix.

---

## 8. Roadmap

| Milestone | Scope | Est. effort (1 dev) |
|---|---|---|
| **M0 — Content app** | Lessons A0–A6, B1–B8 with text, images, demo videos; stance profile; progress | 1–2 weeks |
| **M1 — IMU capture** | Board/pocket mode, calibration, live roll gauge, raw data recording & export (CSV) | 1–2 weeks |
| **M2 — Drill scoring** | Edge FSM, edge change / C-turn / S-turn detection, scores, voice cues, charts | 2–3 weeks |
| **M3 — Video posture** | Record clip, Vision pose, posture metrics, overlay skeleton, IMU sync | 2–3 weeks |
| **M4 — AI coach (optional)** | Backend proxy, LLM summary from metrics, weekly plan | 1 week |
| **M5 — Custom ML (optional)** | Label collected sessions, train Create ML classifier | Later |

**Tip:** record your own sessions in M1 and tune thresholds in M2 from real data before writing more code.

---

## 9. Risks, safety & privacy

| Risk | Mitigation |
|---|---|
| Injury | Safety lesson first, gear checklist, flat/empty area, low speed, never use the phone screen while riding |
| Phone damage in board mount | Padded case/mount, recommend pocket mode for beginners |
| Mount orientation varies | Calibration step + auto-detect axis by largest roll variance |
| Thresholds don't fit everyone | Per-user calibration, adaptive thresholds from the user's own sessions |
| Video pose noisy | Guide the framing (full body, side view, 3–6 m away, good light); smooth joints over time |
| Privacy (video, LLM) | Process video on-device; send only numeric metrics to the LLM, with opt-in |
| LLM wrong advice | LLM only phrases advice based on computed metrics + a fixed tips library; no medical/safety claims |

---

## 10. Open questions

> **Resolved 2026-12-07.** See the [V1 plan](./plan-v1-en.md): both board types, under-deck mount with a pocket fallback, no Apple Watch, curated YouTube lessons, fully offline V1 with no LLM.

1. Primary board type: surfskate only, or also regular skateboards (different thresholds)?
2. Which mount location gives the best roll signal for typical decks — top or bottom?
3. Do we want Apple Watch support for wrist/upper-body rotation?
4. Content source: write our own lessons, or license instructor videos?
5. Is an LLM coach worth the backend + cost for v1, or keep it fully offline?

---

## Appendix — Glossary

| Term | Meaning |
|---|---|
| Heel-side / toe-side edge | Board tilted toward heels / toes |
| Edge change (換刃) | Switching from one edge to the other through flat |
| C-turn | A single complete turn on one edge |
| S-turn | Linked turns alternating edges |
| IMU | Inertial Measurement Unit (accelerometer + gyroscope) |
| Roll | Rotation around the board's long axis = edge angle |
| Yaw rate | Rotation speed around the vertical axis = turning speed |
| Pose estimation | Detecting body joints from images |
| CV (coefficient of variation) | std / mean, used for rhythm consistency |
