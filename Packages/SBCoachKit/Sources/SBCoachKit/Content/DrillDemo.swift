import Foundation

/// A short looping animation of a drill (or of one lesson step), for the lesson and practice screens.
///
/// Each demo is scripted as speed, turn rate, edge angle and the rider's body over time; the path is integrated
/// from them, so the board always leans into the way it turns. Drawn for a regular rider: the toe edge is on the
/// right seen from behind, so a toe-edge turn (positive roll) goes right. Mirror it for goofy.
/// Positions are scaled to fit −1…1 with the aspect ratio kept.
public struct DrillDemo: Sendable {
    public struct Frame: Hashable, Sendable {
        /// Time into the loop, in seconds.
        public let t: Double
        /// Position seen from above, in −1…1: x to the right, y in the riding direction at the start.
        public let x: Double
        public let y: Double
        /// Direction of travel in degrees, 0 = straight ahead at the start, positive = right (toe side).
        public let heading: Double
        /// Edge angle in degrees: positive = toe edge, negative = heel edge.
        public let roll: Double
        /// The rider's body at this moment.
        public let body: Body
    }

    /// The rider, as the animation draws them.
    public struct Body: Hashable, Sendable {
        /// Knee and ankle bend: 0 = standing tall, 1 = deep.
        public var crouch: Double = 0.4
        /// Where the eyes point, in degrees from the board's direction: positive = toward the toe-side turn.
        public var look: Double = 0
        /// Shoulders turned from the board's line, in degrees: positive = toward the toe side.
        public var twist: Double = 0
        /// Back foot off the board, on the ground (pushing or braking): 0…1.
        public var backFootDown: Double = 0
        /// Nose lifted by pressing the tail, in degrees.
        public var noseLift: Double = 0
    }

    /// One part of the animation, with what to do and a tip. Covers `start..<end` of the loop.
    public struct Phase: Hashable, Sendable {
        public let start: Double
        public let end: Double
        public let title: LocalizedText
        public let tip: LocalizedText
    }

    /// Length of one loop, in seconds.
    public let duration: Double
    public let frames: [Frame]
    /// The parts of the loop in order, covering it all. Empty for step demos: the step text says what to do.
    public let phases: [Phase]

    /// Frames per second of `frames`.
    public static let rate = 60.0

    /// The frame at a time, looping.
    public func frame(at time: Double) -> Frame {
        frames[min(max(Int(loopTime(time) * Self.rate), 0), frames.count - 1)]
    }

    /// The phase at a time, looping.
    public func phase(at time: Double) -> (index: Int, phase: Phase)? {
        let t = loopTime(time)
        guard let i = phases.firstIndex(where: { t >= $0.start && t < $0.end }) ?? (phases.isEmpty ? nil : phases.count - 1)
        else { return nil }
        return (i, phases[i])
    }

    private func loopTime(_ time: Double) -> Double {
        let t = time.truncatingRemainder(dividingBy: duration)
        return t < 0 ? t + duration : t
    }

    /// True if the board stays in place (the drill is about tilting or pivoting, not riding).
    public var staysInPlace: Bool {
        let xs = frames.map(\.x), ys = frames.map(\.y)
        return (xs.max()! - xs.min()!) < 1e-9 && (ys.max()! - ys.min()!) < 1e-9
    }

    public init(kind: DrillSpec.Kind) {
        self.init(script: Self.script(kind))
    }

    /// The animation for a lesson step. Icon and diagram steps (`symbol`, `.feet`) show a standing rider.
    public init(step: StepDemo) {
        var script = Self.script(step)
        script.phases = []  // the step text is the caption
        self.init(script: script)
    }

    private init(script: Script) {
        self.duration = script.duration
        self.phases = script.phases

        var raw: [(t: Double, x: Double, y: Double, heading: Double, roll: Double, body: Body)] = []
        var x = 0.0, y = 0.0, heading = 0.0
        let dt = 1 / Self.rate
        let count = Int((script.duration * Self.rate).rounded())
        for i in 0..<count {
            let t = Double(i) * dt
            let m = script.motion(t)
            raw.append((t, x, y, heading, m.roll, m.body))
            let radians = heading * .pi / 180
            x += m.speed * sin(radians) * dt
            y += m.speed * cos(radians) * dt
            heading += m.yaw * dt
        }

        // Fit into −1…1, centred, keeping the aspect ratio.
        let xs = raw.map(\.x), ys = raw.map(\.y)
        let midX = (xs.max()! + xs.min()!) / 2, midY = (ys.max()! + ys.min()!) / 2
        let half = max(xs.max()! - xs.min()!, ys.max()! - ys.min()!) / 2
        let scale = half > 1e-9 ? 1 / half : 0
        frames = raw.map {
            Frame(t: $0.t, x: ($0.x - midX) * scale, y: ($0.y - midY) * scale, heading: $0.heading, roll: $0.roll, body: $0.body)
        }
    }

    // MARK: - Scripts

    private struct Motion {
        var speed: Double
        /// Turn rate, °/s, positive = right.
        var yaw: Double
        /// Edge angle, °.
        var roll: Double
        var body = Body()
    }

    private struct Script {
        let duration: Double
        var phases: [Phase] = []
        let motion: (Double) -> Motion
    }

    /// Edge angle that turns at `yawRate`; a demo lean, not a measured one.
    private static func lean(_ yawRate: Double) -> Double { yawRate / 6 }

    /// 0 → 1 → 0 over `length` seconds, flat at 1 in the middle, smooth at both ends.
    private static func plateau(_ t: Double, _ length: Double, ramp: Double) -> Double {
        guard t > 0, t < length else { return 0 }
        let up = min(t / ramp, 1), down = min((length - t) / ramp, 1)
        let s = min(up, down)
        return s * s * (3 - 2 * s)
    }

    /// A riding body for a turn rate: knees bend deeper the harder the turn, eyes lead into it,
    /// shoulders follow a little (never twisted hard).
    private static func riding(yaw: Double, lookAhead: Double, maxYaw: Double) -> Body {
        let effort = maxYaw > 0 ? min(abs(yaw) / maxYaw, 1) : 0
        return Body(crouch: 0.3 + 0.35 * effort, look: lookAhead * 0.5, twist: yaw * 0.12)
    }

    private static func phase(_ start: Double, _ end: Double, _ titleEN: String, _ titleZH: String,
                              tip tipEN: String, _ tipZH: String) -> Phase {
        Phase(start: start, end: end, title: LocalizedText(en: titleEN, zhTW: titleZH), tip: LocalizedText(en: tipEN, zhTW: tipZH))
    }

    // Turn rates use cos, not sin, so the heading swings evenly either side of straight ahead.

    /// Linked turns, `period` seconds per pair, with a matching body. `quiet` keeps the shoulders still.
    private static func linked(_ t: Double, period: Double, amplitude: Double, quiet: Bool = false, flex: Double = 0.35) -> Motion {
        let yaw = amplitude * cos(2 * .pi * t / period)
        let ahead = amplitude * cos(2 * .pi * (t + period / 8) / period)
        var body = riding(yaw: yaw, lookAhead: ahead, maxYaw: amplitude)
        body.crouch = 0.3 + flex * abs(yaw) / amplitude
        if quiet { body.twist = 0; body.look = ahead * 0.3 }
        return Motion(speed: 1, yaw: yaw, roll: lean(yaw), body: body)
    }

    private static func script(_ kind: DrillSpec.Kind) -> Script {
        switch kind {
        case .steady:
            // Push off, then glide with the board level.
            return Script(duration: 4, phases: [
                phase(0, 1.4, "Push off", "推地出發",
                      tip: "Front foot over the front bolts, pointing forward. Push next to the board with the back foot.",
                      "前腳放在前橋釘上、朝前。後腳在板子旁邊推地。"),
                phase(1.4, 4, "Glide with the board level", "板子水平滑行",
                      tip: "Back foot over the back bolts, both feet across the board, knees soft, eyes forward.",
                      "後腳放回後橋釘上，雙腳橫放，膝蓋放鬆，眼睛看前方。"),
            ]) { t in
                t < 1.4 ? Motion(speed: 0.4 + 0.4 * t, yaw: 0, roll: 0, body: Body(crouch: 0.35, backFootDown: 1))
                        : Motion(speed: 1, yaw: 0, roll: 0, body: Body(crouch: 0.4))
            }

        case .stance:
            // Stand on the board, bend the knees, hold still with the weight centred.
            return Script(duration: 6, phases: [
                phase(0, 2, "Feet in place", "雙腳就位",
                      tip: "Front foot over the front truck's bolts, back foot just in front of the back truck's. About shoulder width.",
                      "前腳在前輪架橋釘上方，後腳在後輪架橋釘前方。約與肩同寬。"),
                phase(2, 3.5, "Bend your knees", "膝蓋微彎",
                      tip: "Ankles and knees soft, hips over your feet, not behind them.",
                      "腳踝和膝蓋放鬆，髖部在雙腳上方，不要往後坐。"),
                phase(3.5, 6, "Weight between your feet", "重心在雙腳之間",
                      tip: "Centred heel to toe: the board stays level. Upper body tall, eyes forward.",
                      "前後刃之間保持中間：板子維持水平。上半身挺直，眼睛看前方。"),
            ]) { t in
                let bend = t < 2 ? 0.1 : t < 3.5 ? 0.1 + 0.35 * (t - 2) / 1.5 : 0.45
                let sway = t < 3.5 ? 0 : 0.8 * sin(2 * .pi * (t - 3.5) / 2.5)
                return Motion(speed: 0, yaw: 0, roll: sway, body: Body(crouch: bend))
            }

        case .edgeHold:
            // Toe edge, back to flat, heel edge: a gentle drift each way.
            return Script(duration: 6, phases: [
                phase(0, 3, "Hold the toe edge", "維持前刃",
                      tip: "Press your toes and bend your knees forward. Same pressure the whole time.",
                      "腳尖下壓，膝蓋往前彎。全程維持一樣的壓力。"),
                phase(3, 6, "Hold the heel edge", "維持後刃",
                      tip: "Press your heels and sit back a little, like on a chair. Keep looking ahead.",
                      "腳跟下壓，臀部微微往後坐，像坐椅子。眼睛持續看前方。"),
            ]) { t in
                let toe = plateau(t, 3, ramp: 0.6), heel = plateau(t - 3, 3, ramp: 0.6)
                let yaw = 20 * (toe - heel)
                return Motion(speed: 1, yaw: yaw, roll: 12 * (toe - heel),
                              body: Body(crouch: 0.4 + 0.15 * (toe + heel), look: yaw * 0.8, twist: yaw * 0.2))
            }

        case .rocking:
            // Standing still, rocking heel ↔ toe.
            return Script(duration: 3, phases: [
                phase(0, 1.5, "Press your toes", "腳尖下壓",
                      tip: "Ankles and knees move the board, not the upper body.", "用腳踝和膝蓋帶動板子，不是上半身。"),
                phase(1.5, 3, "Press your heels", "腳跟下壓",
                      tip: "Go back through flat, then onto the heels. About 2 s per side.", "經過平板再到腳跟。每邊約 2 秒。"),
            ]) { t in
                let roll = 12 * sin(2 * .pi * t / 3)
                return Motion(speed: 0, yaw: 0, roll: roll, body: Body(crouch: 0.4 + 0.15 * abs(roll) / 12))
            }

        case .edgeChange:
            // Quick switches between edges while rolling: short, sharp wiggles.
            return Script(duration: 4, phases: [
                phase(0, 0.8, "On the toe edge", "在前刃上", tip: "Knees bent, pressure on the toes.", "膝蓋彎曲，壓力在腳尖。"),
                phase(0.8, 1.2, "Rise: the board goes flat", "站高：板子回平",
                      tip: "Stand up a little to release the edge. No jump.", "稍微站高釋放刃。不要跳。"),
                phase(1.2, 2.8, "Sink onto the heel edge", "下沉到後刃",
                      tip: "Weight over the heels, knees bend again.", "重心移到腳跟，膝蓋再彎下去。"),
                phase(2.8, 3.2, "Rise: the board goes flat", "站高：板子回平",
                      tip: "One flowing move of about half a second.", "一個流暢的動作，約半秒。"),
                phase(3.2, 4, "Sink onto the toe edge", "下沉到前刃",
                      tip: "Same rhythm both ways.", "兩邊節奏一樣。"),
            ]) { t in
                let side = tanh(4 * cos(2 * .pi * t / 2))
                let yaw = 30 * side
                return Motion(speed: 1, yaw: yaw, roll: 10 * side,
                              body: Body(crouch: 0.2 + 0.4 * abs(side), look: yaw * 0.6, twist: yaw * 0.1))
            }

        case .cTurn:
            // Straight in, one long turn on the toe edge (about 150°), straight out.
            return Script(duration: 5, phases: [
                phase(0, 0.8, "Ride straight", "直線滑行", tip: "Knees soft, board flat.", "膝蓋放鬆，板子平。"),
                phase(0.8, 1.3, "Look into the turn", "看向轉彎方向",
                      tip: "Head and front shoulder turn first, then roll onto the edge.", "頭和前肩先轉，再壓上刃。"),
                phase(1.3, 3.7, "Hold the edge", "維持刃",
                      tip: "Keep the pressure all the way. Bend deeper as the turn tightens.", "全程維持壓力。轉彎變小時膝蓋彎得更深。"),
                phase(3.7, 5, "Come out flat", "回平出彎", tip: "Rise a little and let the board go straight.", "稍微站高，讓板子回到直線。"),
            ]) { t in
                let yaw = 50 * plateau(t - 0.8, 3.4, ramp: 0.5)
                let ahead = 50 * plateau(t - 0.4, 3.4, ramp: 0.5)
                return Motion(speed: 1, yaw: yaw, roll: lean(yaw), body: riding(yaw: yaw, lookAhead: ahead * 1.6, maxYaw: 50))
            }

        case .sTurn:
            // Linked turns with an even rhythm.
            return Script(duration: 4, phases: [
                phase(0, 0.8, "Toe-side turn", "前刃轉彎", tip: "Sink and press your toes. Eyes on the end of the turn.", "下沉、腳尖施壓。眼睛看轉彎出口。"),
                phase(0.8, 1.2, "Rise and change edges", "站高換刃",
                      tip: "Before the board goes across, stand up a little: the board goes flat.", "板子還沒橫過來前稍微站高，讓板子回平。"),
                phase(1.2, 2.8, "Heel-side turn", "後刃轉彎", tip: "Sink, sit back a little, press your heels.", "下沉，微微往後坐，腳跟施壓。"),
                phase(2.8, 3.2, "Rise and change edges", "站高換刃", tip: "Count it: up – down – up – down.", "數節奏：起—壓—起—壓。"),
                phase(3.2, 4, "Toe-side again", "再一次前刃", tip: "Make both turns the same length.", "兩邊轉彎一樣長。"),
            ]) { t in linked(t, period: 4, amplitude: 90) }

        case .pivot:
            // Roll in, kick the nose round 90°, roll out.
            return Script(duration: 4, phases: [
                phase(0, 1.4, "Roll in", "滑入", tip: "Back foot moves onto the tail.", "後腳移到板尾上。"),
                phase(1.4, 2.4, "Press the tail, turn your shoulders", "壓板尾、轉肩膀",
                      tip: "Lift the front wheels just a little; the board follows the shoulders.", "前輪只要稍微離地；板子跟著肩膀轉。"),
                phase(2.4, 4, "Nose down, roll out", "放下板頭，滑出", tip: "Put the front wheels down gently.", "前輪輕輕放下。"),
            ]) { t in
                let spin = plateau(t - 1.5, 0.8, ramp: 0.3)
                let lead = plateau(t - 1.3, 0.9, ramp: 0.3)
                return Motion(speed: 1 - spin, yaw: 180 * spin, roll: 0,
                              body: Body(crouch: 0.45, look: 60 * lead, twist: 50 * lead, noseLift: 10 * spin))
            }

        case .radiusLadder:
            // Three sets of turns, each shorter and tighter than the one before.
            return Script(duration: 9, phases: [
                phase(0, 3, "Wide, slow turns", "大而慢的轉彎", tip: "Long arcs, plenty of time on each edge.", "弧線長，每個刃停留久一點。"),
                phase(3, 6, "Medium turns", "中等轉彎", tip: "Without stopping, change edges a bit sooner.", "不要停，早一點換刃。"),
                phase(6, 9, "Tight, quick turns", "小而快的轉彎", tip: "Sink and rise faster. Keep the beat even.", "壓和起都快一點。節奏保持平均。"),
            ]) { t in
                let set = min(Int(t / 3), 2)
                let period = [3.0, 2.0, 1.5][set]
                let amplitude = [45.0, 70.0, 95.0][set]
                return linked(t - Double(set) * 3, period: period, amplitude: amplitude)
            }

        case .figure8:
            // A full loop on the toe edge, then a full loop on the heel edge.
            return Script(duration: 8, phases: [
                phase(0, 4, "Loop on the toe edge", "前刃繞一圈", tip: "Keep looking into the circle, knees bent.", "眼睛持續看圓圈內側，膝蓋彎曲。"),
                phase(4, 8, "Loop on the heel edge", "後刃繞一圈", tip: "Change edges between the marks; same size, same speed.", "在兩個標記之間換刃；大小、速度一樣。"),
            ]) { t in
                let yaw: Double = t < 4 ? 90 : -90
                return Motion(speed: 1, yaw: yaw, roll: lean(yaw), body: riding(yaw: yaw, lookAhead: yaw, maxYaw: 90))
            }

        case .ticTac:
            // Short quick nose swings, pivoting on the back wheels, moving slowly forward.
            return Script(duration: 3, phases: [
                phase(0, 3, "Swing the nose: tic, tac", "擺動板頭：tic、tac",
                      tip: "Back foot on the tail, turn shoulders and hips. An even beat matters more than big swings.",
                      "後腳在板尾，轉動肩膀和髖部。節奏平均比擺幅大更重要。"),
            ]) { t in
                let yaw = 150 * cos(2 * .pi * t / 0.75)
                let lead = 150 * cos(2 * .pi * (t + 0.1) / 0.75)
                return Motion(speed: 0.4, yaw: yaw, roll: 0, body: Body(crouch: 0.5, look: lead * 0.1, twist: lead * 0.2, noseLift: 6))
            }
        }
    }

    private static func script(_ step: StepDemo) -> Script {
        switch step {
        case .gear, .flatGround, .scanGround, .fall, .noPhone, .findStance, .marks, .feet, .stance:
            return Script(duration: 3) { t in
                Motion(speed: 0, yaw: 0, roll: 0.6 * sin(2 * .pi * t / 3), body: Body(crouch: 0.45))
            }
        case .push:
            // Two pushes, then the back foot goes back on the board.
            return Script(duration: 4) { t in
                let pushing = t < 2.4
                let stroke = pushing ? (sin(2 * .pi * t / 1.2) + 1) / 2 : 0
                return Motion(speed: 0.3 + 0.25 * min(t, 2.4), yaw: 0, roll: 0,
                              body: Body(crouch: 0.35 + 0.15 * stroke, backFootDown: pushing ? 1 : 0))
            }
        case .glide:
            return Script(duration: 3) { _ in Motion(speed: 1, yaw: 0, roll: 0, body: Body(crouch: 0.4)) }
        case .brake:
            // The back foot drags lightly and the board slows down.
            return Script(duration: 4) { t in
                let dragging = t > 0.8 && t < 3.6
                return Motion(speed: max(1 - 0.32 * max(t - 0.8, 0), 0.1), yaw: 0, roll: 0,
                              body: Body(crouch: 0.55, backFootDown: dragging ? 1 : 0))
            }
        case .heelPress, .toePress:
            let sign: Double = step == .toePress ? 1 : -1
            return Script(duration: 3) { t in
                let p = plateau(t, 2.6, ramp: 0.7)
                return Motion(speed: 0, yaw: 0, roll: 11 * sign * p, body: Body(crouch: 0.4 + 0.15 * p))
            }
        case .rock:
            return script(DrillSpec.Kind.rocking)
        case .heelTurn, .toeTurn:
            let sign: Double = step == .toeTurn ? 1 : -1
            return Script(duration: 4) { t in
                let yaw = 45 * sign * plateau(t - 0.6, 2.8, ramp: 0.6)
                let ahead = 45 * sign * plateau(t - 0.3, 2.8, ramp: 0.6)
                return Motion(speed: 1, yaw: yaw, roll: lean(yaw), body: riding(yaw: yaw, lookAhead: ahead * 1.5, maxYaw: 45))
            }
        case .edgeChange:
            return script(DrillSpec.Kind.edgeChange)
        case .sTurn:
            return script(DrillSpec.Kind.sTurn)
        case .lookAhead:
            // Eyes go to the exit of the turn first; the board follows.
            return Script(duration: 4) { t in
                let look = 60 * plateau(t - 0.4, 2.6, ramp: 0.4)
                let yaw = 40 * plateau(t - 1.1, 2.4, ramp: 0.6)
                return Motion(speed: 1, yaw: yaw, roll: lean(yaw), body: Body(crouch: 0.45, look: look, twist: yaw * 0.12))
            }
        case .flexExtend:
            // Knees bent before the turn, a little deeper through it, never standing up straight.
            return Script(duration: 4) { t in linked(t, period: 4, amplitude: 70, flex: 0.3) }
        case .quietUpperBody:
            // The legs turn the board; shoulders and head stay calm.
            return Script(duration: 4) { t in linked(t, period: 4, amplitude: 80, quiet: true) }
        case .pivot:
            return script(DrillSpec.Kind.pivot)
        case .ticTac:
            return script(DrillSpec.Kind.ticTac)
        case .ladder:
            return script(DrillSpec.Kind.radiusLadder)
        case .figure8:
            return script(DrillSpec.Kind.figure8)
        }
    }
}
