# SBCoach — S-turn Improvement Plan (English)

> What to add after V1 so the app teaches **snowboard S-turns on a skateboard** better. It is based on three AI-written guides in issues [#7 (Claude)](https://github.com/yennanliu/SBCoach/issues/7), [#8 (GPT)](https://github.com/yennanliu/SBCoach/issues/8) and [#9 (Gemini)](https://github.com/yennanliu/SBCoach/issues/9), compared with what V1 already ships ([plan v1](./plan-v1-en.md), [design doc](./design-doc-en.md)).

| | |
|---|---|
| Status | Draft v0.1 |
| Date | 2026-12-08 |
| Other language | [繁體中文版](./plan-s-turn-zh-tw.md) |

---

## 1. What the three guides agree on

All three guides teach the same progression and the same limits. V1 already covers most of the progression.

| Idea (from the guides) | #7 | #8 | #9 | Already in V1? |
|---|:-:|:-:|:-:|---|
| Stance first: knees bent, weight centered, eyes forward | ✅ | ✅ | ✅ | A2 Standing balance, B1 Snowboard stance (text only) |
| Weight shift front/back and heel/toe before turning | ✅ | ✅ | ✅ | B2 Static edge rocking |
| Single-edge turns first (heel side, then toe side) | ✅ | ✅ | ✅ | A5 Gentle lean turns, B3 Single-edge glide, B5 C-turn |
| Link turns with a steady rhythm: press → rise → change edge | ✅ | ✅ | ✅ | B4 Edge change, B6 S-turn (rhythm CV, heel/toe symmetry) |
| Look at the exit of the turn; the upper body leads, but **not too much** shoulder rotation | ✅ | ✅ | ✅ | B8 Upper body (video, V2 backlog) |
| **Vary the turn radius**: wide → medium → tight, to control speed | | ✅ | ✅ | ❌ Not in V1 |
| **Figure 8** to train both directions evenly | | ✅ | | ❌ |
| **Tic-tac** on flat ground for rhythm and upper/lower body coordination | | | ✅ | ❌ |
| Ride without putting a foot down (5–10 linked turns) | | ✅ | | ❌ Not measured |
| Keep the feet still ("as if strapped in"); front foot angled 15–20° | ✅ | | | ❌ Not in lesson text |
| Weekly plan: 3 × 30–40 min, time split 35 % carving / 30 % S-turn / 20 % weight shift / 15 % stance | | ✅ | | ❌ |
| Self-check after each session (8 items) and filming from the front and side | ✅ | ✅ | | ❌ |
| **What does not transfer**: skidding, speed control by skidding, binding leverage, real edge grip | ✅ | ✅ | ✅ | Partly (design doc §2, not shown in the app) |
| On snow: start on a green run, low speed, add skidding separately | ✅ | | ✅ | ❌ |
| Board type matters a lot (street board / longboard / surfskate) | | ✅ | ✅ | Surfskate + regular profiles; **no longboard** |
| Safety: gear, check the ground for stones, leaves, cracks and water | ✅ | ✅ | ✅ | A0 checks pebbles, cracks and wet spots (no leaves, not "before every session") |

The "Already in V1?" column describes the app before this plan. What has been built since is marked in §4.

**Takeaway:** the core drill path (B2 → B4 → B5 → B6) matches what the guides recommend. The gaps are in **variety** (radius, figure 8, tic-tac), **structure** (a weekly plan), **self-review** (checklist, filming) and **expectations** (what transfers to snow, and what to do on day one on snow).

---

## 2. Improvement ideas

Grouped by effort. Each idea says which issue it comes from and how the phone checks it, if it can.

### P1 — Content only (`lessons.json` + text; no new analysis code)

| # | Idea | Source | Change |
|---|---|---|---|
| 1 | **"What transfers to snow" card** | #7 table, #8 §4, #9 | A short card before Part B: ✅ stance, eyes/upper body, weight shift, edge-change rhythm, heel/toe pressure feel; ❌ skidding, speed control, binding leverage. Sets honest expectations |
| 2 | **Feet stay put** tip | #7 | Add to B1/B3/B6 steps: "Don't move your feet during the run, as if you were strapped in. Angle the front foot 15–20° forward" |
| 3 | **Common mistakes** on B6 | #8 §4.3 | Upper body turns first and the legs lag; back foot kicks the board around; leaning back on toe-side turns; stopping between turns |
| 4 | **Ground check** in A0 | #9 | Add "Scan your line for stones, leaves, cracks and wet patches" to the safety checklist |
| 5 | **First day on snow** card | #7 tip 4, #9 | After B6 passes: "Do a few slow S-turns on a green run to find the rhythm again, then add skidding for speed control. Skidding can't be trained on a skateboard" |
| 6 | **Board-type advice** in setup | #8, #9 | In profile setup: surfskate or longboard recommended for carving; street board works with looser trucks |

### P2 — New drills using the metrics we already have

The edge state machine already gives turn duration, peak edge angle, heading change and edge-change timing. These drills reuse them with new pass rules.

| # | Drill | Source | Pass criteria (draft, tune with recordings) |
|---|---|---|---|
| B9 | **Radius ladder** (wide → medium → tight) | #8 step 5, #9 table | ≥ 9 turns, split in order into wide, medium and tight thirds (the rider may pause between sets or ride straight through). Each third's mean turn duration ≤ 85 % of the one before. Rhythm CV ≤ 30 % inside each third. **Done in step 2** |
| B10 | **Figure 8** | #8 step 4 | Within one run, the heading rises by ≥ 300° somewhere and drops by ≥ 300° somewhere (a full loop each way). Heel/toe peak ratio 0.7–1.3. Loops are shown as bigger/smaller, since left/right depends on stance. **Done in step 4** |
| A7 | **Tic-tac** (flat ground) | #9 stage 2 | ≥ 10 yaw swings of ≥ 20° each (heading turning points, 20° zigzag filter; only confirmed turning points count), with a steady beat (CV ≤ 30 %). **Done in step 4** |
| B6+ | **S-turn, no foot down** | #8 checklist | B6 rules plus 10 linked turns (8 before step 7) in a row, with no push or foot-down event in between (see §3, risk R2). **Done in step 5, as lesson B11** |

New `DrillSpec.kind` values: `.radiusLadder`, `.figure8`, `.ticTac`. `.sTurn` gets an optional `noFootDown` flag.

### P3 — New app features

| # | Feature | Source | Notes |
|---|---|---|---|
| F1 | **Weekly plan** | #8 §5, §8 | 3 sessions a week, 30–40 min. Session templates: Day 1 Balance & weight shift, Day 2 Carving & S-turn, Day 3 Control & consistency. Each block links to a drill. Local reminders (opt-in). Show the 35/30/20/15 time split on the progress screen |
| F2 | **Post-session self-check** | #8 §6, #7 tip 1 | After a session: 8 yes/no items (knees soft, turned by weight not by kicking, even left/right arcs, no foot down, varied radius, no over-rotation of shoulders…). Saved with the session. The results screen shows the phone's verdict next to the rider's own answer, so they can see where they disagree |
| F3 | **Filming guide** | #7 tip 1 | How to film from the front and from the side, and what to look for: sitting back, looking at the feet, upper body leading. Prepares the data for V2 video posture (B7, B8) |
| F4 | **Longboard profile** | #8 | Third entry in `BoardProfiles.json`. Starting thresholds between regular and surfskate (enter 5°, exit 2.5°, target peak 10°). Tune with recordings |

---

## 3. Risks and open questions

| # | Risk / question | Plan |
|---|---|---|
| R1 | Radius ladder: is turn duration a good stand-in for radius? Speed changes too | Check with recordings. If not, use heading rate (°/s) at the turn apex |
| R2 | Can we detect a foot down or a push from an under-deck IMU? | A push shows as a periodic vertical/forward acceleration spike with the board flat. Record 20 runs with and without pushes before promising this. If it's unreliable, keep it as a self-check item only (F2) |
| R3 | Tic-tac on a surfskate vs a street board looks very different | Separate yaw thresholds per board profile, like the other drills |
| R4 | Shoulder over-rotation can't be seen by a phone on the board | Stays in F2 (self-check) and V2 video (B8). Don't fake it with IMU heuristics |
| R5 | Four new drills make the course longer | B9, B10 and A7 are **optional** and don't block unlocking. B6+ replaces B6 as the final "graduation" drill |

---

## 4. Suggested order

1. **P1 content** (about 2 days): one PR that changes `lessons.json` and the localized strings, with UI tests for the new cards. — **done, PR #11**
2. **B9 Radius ladder + F4 Longboard profile** (about 1 week): highest value from the guides, and it reuses existing metrics. Collect 10 recordings per board type first. — **done, PR #12**
3. **F2 Self-check + F1 Weekly plan** (about 1 week): adds structure and starts collecting the rider's own view of each session. — **done, PR #13** (reminders: PR #16)
4. **B10 Figure 8, A7 Tic-tac** (about 1 week). — **done, PR #14**
5. **B6+ no foot down**: only after the R2 spike shows that detection works.
   - **5a. R2 spike tools** — **done, PR #18**:
     - Recordings now keep the acceleration (`ax,ay,az` columns); older files still load.
     - An experimental `PushDetector` looks for bursts of acceleration along the board while it rides flat.
     - Sensor check can label a run "With pushes" or "No pushes".
     - `sbcoach-analyze --pushes <files>` shows how often each label is detected correctly.
   - **5b. Record and decide**:
     - Record about 10 runs of each label for each board type.
     - If at least 90 % of "With pushes" runs show a push and at least 90 % of "No pushes" runs show none, build B6+ on the detector.
     - If not, B6+ counts linked turns only, and "no foot down" stays a self-check item (F2).
   - **5c. B6+ as lesson B11** — **done, PR #20**, from a dry run on **simulated** recordings:
     - Dry run: 60 generated rides (surfskate, longboard and street board; 10 "With pushes" and 10 "No pushes" each) with S-turns, wheel vibration, cracks and pumping.
       - The first run found every push but flagged one crack on a surfskate as a push. Pushes now must last at least 0.2 s (a leg stroke; a crack is a jolt of a few hundredths of a second).
       - After that change: 100 % on both labels for all three boards, also on a fresh set of 60 rides.
     - B11 "S-turn, no foot down": 8 linked turns (10 since step 7), and a push or foot down after the first turn breaks the chain (pushing off at the start is fine). Not optional: it is the graduation drill (R5). Day 3 of the weekly plan uses it.
     - Without acceleration (older recordings) or with the phone in a pocket, pushes can't be known: B11 then counts linked turns only.
     - The self-check item "I didn't put a foot down" now shows the phone's answer after a B11 run.
     - **Still to do with real rides:** record the labelled runs in Sensor check and run `sbcoach-analyze --pushes`. If a board type falls below 90 %, tune `PushDetector` (threshold 0.15 g, minimum 0.2 s).
6. **F3 Filming guide**: together with V2 video posture. — **guide done early, PR #15** (the video analysis itself stays in V2)
7. **Demos, basic stance and the 4-week program** — **this PR**:
   - **Demo animation**: the rider is drawn on the board. From above, you see the feet on the deck, the shoulder line and where the eyes look. From behind, the knees bend and the back foot steps down to push or brake. Each drill's animation is split into steps with a tip for each, and the step playing now is highlighted. A "How to stand" diagram shows the trucks and bolts, which foot goes where (mirrored for goofy) and shoulder width, with a warning not to stand on the nose.
   - **A demo on every lesson step**: an icon for gear and safety steps, the foot diagram for foot placement, and a small rider animation for the rest.
   - **B1 is now "Basic stance"**. The front foot goes over the front truck's bolts, the back foot just in front of the back truck, about shoulder width apart, knees soft, weight between the feet.
     - **What the phone checks**: the board stays level (weight centred heel to toe, at most 2° off) and steady (at most 1.5° of wobble) for 10 s.
     - **What it can't check**: where the feet are. The app says so and points to the diagram.
   - **4-week program** on the weekly plan, from the coach's outline:
     - Week 1: stance and weight shift.
     - Week 2: carving on one edge, and symmetry.
     - Week 3: continuous S-turns and figure 8. Success: 10 S-turns, no foot down, smooth both ways, no balance loss.
     - Week 4: flexion and extension, look ahead, quiet upper body.
     - Each exercise links to the lessons that train it. New optional lessons B12–B14 cover week 4. These have no phone check yet.
   - B11 now asks for 10 linked turns, the week-3 target. Any foot down after the first turn fails it, even one after the chain ends.
