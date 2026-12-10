import SBCoachKit
import SwiftUI

/// A looping animation of a drill: the rider and board from above and from behind, the steps of the
/// animation with a tip for each (the current one highlighted), and where to put the feet.
/// Mirrored for goofy riders; holds still with Reduce Motion on.
struct DrillDemoView: View {
    private let demo: DrillDemo
    /// Full version (lesson screen): the list of steps and the stance diagram. Otherwise just the current step.
    private let detailed: Bool

    init(kind: DrillSpec.Kind, detailed: Bool = true) {
        demo = DrillDemo(kind: kind)
        self.detailed = detailed
    }

    /// Played a little slower than real time, so each step can be followed.
    static let speed = 0.6

    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            // With Reduce Motion, show one moment a quarter of the way in: on an edge for most drills.
            let time = reduceMotion ? demo.duration / 4 : context.date.timeIntervalSince(start) * Self.speed
            let frame = demo.frame(at: time)
            let current = demo.phase(at: time)
            VStack(alignment: .leading, spacing: 12) {
                DemoPanels(demo: demo, frame: frame, mirrored: stance == .goofy, height: 170)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Demo animation"))
                    .accessibilityIdentifier("drillDemo")
                if detailed {
                    PhaseList(phases: demo.phases, current: current?.phase)
                    DisclosureGroup {
                        StanceGuideView()
                    } label: {
                        Label("How to stand", systemImage: "figure.stand")
                    }
                } else if let current {
                    PhaseCaption(phase: current.phase, index: current.index, count: demo.phases.count)
                }
            }
        }
        .onAppear { start = .now }
    }
}

/// The small animation next to one lesson step: an icon, the foot diagram, or the rider on the board.
struct StepDemoView: View {
    let step: StepDemo

    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        Group {
            if let symbol = step.symbol {
                Image(systemName: symbol)
                    .font(.system(size: 34))
                    .foregroundStyle(.tint)
                    .pulsing(!reduceMotion, repeating: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.tint.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else if step == .feet {
                StanceDiagram(mirrored: stance == .goofy)
                    .background(.tint.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                let demo = DrillDemo(step: step)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                    let time = reduceMotion ? demo.duration / 4 : context.date.timeIntervalSince(start)
                    DemoPanels(demo: demo, frame: demo.frame(at: time), mirrored: stance == .goofy, height: 110, captions: false)
                }
            }
        }
        .frame(height: 110)
        .onAppear { start = .now }
        .accessibilityHidden(true)  // the step text says it all
    }
}

/// "From above" and "From behind", side by side.
private struct DemoPanels: View {
    let demo: DrillDemo
    let frame: DrillDemo.Frame
    let mirrored: Bool
    let height: Double
    var captions = true

    var body: some View {
        HStack(spacing: 12) {
            panel("From above") { TopView(demo: demo, frame: frame, mirrored: mirrored) }
            panel("From behind") { RearView(frame: frame, mirrored: mirrored, showsLabels: captions) }
        }
        .frame(height: height)
    }

    private func panel(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 4) {
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.tint.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            if captions {
                Text(title).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// The steps of the animation, each with its tip; the one playing now is highlighted.
private struct PhaseList: View {
    let phases: [DrillDemo.Phase]
    let current: DrillDemo.Phase?

    /// Repeated steps (e.g. every edge change) are listed once.
    private var unique: [DrillDemo.Phase] {
        var seen = Set<LocalizedText>()
        return phases.filter { seen.insert($0.title).inserted }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(unique.enumerated()), id: \.offset) { index, phase in
                let active = phase.title == current?.title
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(active ? Color.white : Color.accentColor)
                        .frame(width: 20, height: 20)
                        .background(active ? Color.accentColor : Color.accentColor.opacity(0.12), in: .circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(phase.title.current).font(.subheadline.bold())
                        Text(phase.tip.current).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .opacity(current == nil || active ? 1 : 0.55)
                .animation(.easeInOut(duration: 0.2), value: active)
            }
        }
    }
}

/// Just the step playing now, for the practice screen.
private struct PhaseCaption: View {
    let phase: DrillDemo.Phase
    let index: Int
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(phase.title.current).font(.subheadline.bold())
            Text(phase.tip.current).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Where the feet go, with the points to remember.
struct StanceGuideView: View {
    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            StanceDiagram(mirrored: stance == .goofy, labelled: true)
                .frame(height: 150)
                .background(.tint.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            ForEach(StanceGuide.points, id: \.self) { point in
                Label(point.current, systemImage: "checkmark.circle")
                    .font(.footnote)
            }
            Label(StanceGuide.warning.current, systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(.orange)
            Text("The phone checks that your weight is centred and steady. It can't see your feet, so check where they are with this picture.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 6)
    }
}

/// The board from above with its trucks and bolts, and where each foot goes.
/// Regular: the nose points right (the rider faces the toe edge, at the bottom). Goofy: mirrored.
struct StanceDiagram: View {
    let mirrored: Bool
    var labelled = false

    var body: some View {
        Canvas { context, size in
            let length: Double = min(Double(size.width) - 30, 300.0, Double(size.height) * (labelled ? 1.6 : 2.4))
            let width: Double = length * 0.27
            let center = (x: Double(size.width / 2), y: Double(size.height * (labelled ? 0.42 : 0.5)))
            // Position along the deck, 0 = tail end, 1 = nose end.
            func x(_ along: Double) -> Double {
                let offset = (along - 0.5) * length
                return center.x + (mirrored ? -offset : offset)
            }

            // Wheels, then the deck, then the truck bolts.
            for along in [StanceGuide.backTruck, StanceGuide.frontTruck] {
                for side in [-1.0, 1.0] {
                    let wheel = CGRect(x: x(along) - width * 0.14, y: center.y + side * width * 0.5 - width * 0.12,
                                       width: width * 0.28, height: width * 0.24)
                    context.fill(Path(roundedRect: wheel, cornerRadius: 3), with: .color(.secondary.opacity(0.5)))
                }
            }
            let deck = CGRect(x: center.x - length / 2, y: center.y - width / 2, width: length, height: width)
            context.fill(Path(roundedRect: deck, cornerRadius: width / 2), with: .color(.accentColor.opacity(0.85)))
            for along in [StanceGuide.backTruck, StanceGuide.frontTruck] {
                for dx in [-1.0, 1.0] {
                    for dy in [-1.0, 1.0] {
                        let bx: Double = x(along) + dx * width * 0.1 - 2
                        let by: Double = center.y + dy * width * 0.16 - 2
                        let bolt = CGRect(x: bx, y: by, width: 4, height: 4)
                        context.fill(Path(ellipseIn: bolt), with: .color(.white.opacity(0.9)))
                    }
                }
            }

            // Feet across the board, the front one angled toward the nose.
            func foot(_ along: Double, angle: Double, label: LocalizedStringKey) {
                var c = context
                c.translateBy(x: x(along), y: center.y)
                c.rotate(by: .degrees(90 + (mirrored ? angle : -angle)))
                let shoe = CGRect(x: -width * 0.55, y: -width * 0.17, width: width * 1.1, height: width * 0.34)
                c.fill(Path(roundedRect: shoe, cornerRadius: width * 0.17), with: .color(.primary.opacity(0.75)))
                if labelled {
                    context.draw(Text(label).font(.caption2.bold()), at: CGPoint(x: x(along), y: center.y - width * 0.9))
                }
            }
            foot(StanceGuide.frontFoot, angle: StanceGuide.frontFootAngle, label: mirrored ? "Front foot (right)" : "Front foot (left)")
            foot(StanceGuide.backFoot, angle: StanceGuide.backFootAngle, label: mirrored ? "Back foot (left)" : "Back foot (right)")

            guard labelled else { return }
            // Shoulder width between the feet, and which end is which.
            let y = center.y + width * 0.95
            var span = Path()
            span.move(to: CGPoint(x: x(StanceGuide.backFoot), y: y))
            span.addLine(to: CGPoint(x: x(StanceGuide.frontFoot), y: y))
            context.stroke(span, with: .color(.secondary), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            context.draw(Text("Shoulder width").font(.caption2).foregroundColor(.secondary),
                         at: CGPoint(x: center.x, y: y + 10))
            context.draw(Text("Nose").font(.caption2).foregroundColor(.secondary), at: CGPoint(x: x(1.06), y: center.y))
            context.draw(Text("Tail").font(.caption2).foregroundColor(.secondary), at: CGPoint(x: x(-0.06), y: center.y))
            context.draw(Text("Toe edge").font(.caption2).foregroundColor(.secondary),
                         at: CGPoint(x: center.x, y: center.y + width * 0.5 + 9))
        }
    }
}

/// The path seen from above, with the rider's board moving along it: feet on the deck,
/// the shoulder line (turned by any upper-body twist) and where the eyes point.
private struct TopView: View {
    let demo: DrillDemo
    let frame: DrillDemo.Frame
    let mirrored: Bool

    var body: some View {
        Canvas { context, size in
            let inset = 26.0
            let side = min(size.width, size.height) - 2 * inset
            func point(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: size.width / 2 + (mirrored ? -x : x) * side / 2,
                        y: size.height / 2 - y * side / 2)
            }

            if !demo.staysInPlace {
                var path = Path()
                path.move(to: point(demo.frames[0].x, demo.frames[0].y))
                for f in demo.frames.dropFirst() { path.addLine(to: point(f.x, f.y)) }
                context.stroke(path, with: .color(.secondary.opacity(0.45)),
                               style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
            }

            // The board: nose up at heading 0, turning clockwise (right) for positive heading.
            let scale = min(size.height / 150, 1.2) * (demo.staysInPlace ? 1.6 : 1)
            var board = context
            let at = point(frame.x, frame.y)
            board.translateBy(x: at.x, y: at.y)
            board.rotate(by: .degrees(mirrored ? -frame.heading : frame.heading))
            board.scaleBy(x: scale, y: scale)
            let deck = CGRect(x: -8, y: -26, width: 16, height: 52)
            board.fill(Path(roundedRect: deck, cornerRadius: 8), with: .color(.accentColor))

            // Feet across the deck: front foot near the nose, back foot near the tail.
            let flip: Double = mirrored ? -1 : 1
            for (y, angle) in [(-14.0, StanceGuide.frontFootAngle), (12.0, StanceGuide.backFootAngle)] {
                var foot = board
                foot.translateBy(x: 0, y: y)
                foot.rotate(by: .degrees(-angle * flip))
                foot.fill(Path(roundedRect: CGRect(x: -9, y: -2.5, width: 18, height: 5), cornerRadius: 2.5),
                          with: .color(.primary.opacity(0.75)))
            }
            // A pushing or braking back foot is on the ground beside the board, on the toe side.
            if frame.body.backFootDown > 0 {
                board.fill(Path(ellipseIn: CGRect(x: 10 * flip - 4, y: 6, width: 8, height: 13)),
                           with: .color(.orange.opacity(frame.body.backFootDown)))
            }
            // Shoulders: in line with the board, turned by the twist.
            var shoulders = board
            shoulders.rotate(by: .degrees(frame.body.twist * flip))
            var line = Path()
            line.move(to: CGPoint(x: 0, y: -15))
            line.addLine(to: CGPoint(x: 0, y: 15))
            shoulders.stroke(line, with: .color(.primary.opacity(0.35)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            // Head and the direction of the eyes: along the travel (nose) direction, turned by `look`.
            board.fill(Path(ellipseIn: CGRect(x: -5, y: -5, width: 10, height: 10)), with: .color(.primary.opacity(0.8)))
            var eyes = board
            eyes.rotate(by: .degrees(frame.body.look * flip))
            var gaze = Path()
            gaze.move(to: CGPoint(x: 0, y: -7))
            gaze.addLine(to: CGPoint(x: 0, y: -40))
            eyes.stroke(gaze, with: .color(.orange), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 3]))
        }
    }
}

/// The board seen from behind, tilting onto its toe or heel edge (angle shown 1.5× so it's easy to see),
/// with the rider in profile on it: knees bending, leaning with the board, the back foot stepping down to push.
private struct RearView: View {
    let frame: DrillDemo.Frame
    let mirrored: Bool
    var showsLabels = true

    var body: some View {
        VStack(spacing: 2) {
            Canvas { context, size in
                let ground = size.height - 12
                let center = CGPoint(x: size.width / 2, y: ground - 14)
                var floor = Path()
                floor.move(to: CGPoint(x: 8, y: ground))
                floor.addLine(to: CGPoint(x: size.width - 8, y: ground))
                context.stroke(floor, with: .color(.secondary.opacity(0.4)), lineWidth: 1)

                // Wheels and truck stay on the ground; only the deck tilts over them, like a real board.
                let width = min(size.width - 40, 110.0)
                for x in [-width / 2 + 10, width / 2 - 18] {
                    context.fill(Path(roundedRect: CGRect(x: center.x + x, y: ground - 9, width: 8, height: 9), cornerRadius: 2),
                                 with: .color(.secondary))
                }
                var truck = Path()
                truck.move(to: CGPoint(x: center.x, y: center.y - 2))
                truck.addLine(to: CGPoint(x: center.x - 9, y: ground - 4))
                truck.addLine(to: CGPoint(x: center.x + 9, y: ground - 4))
                truck.closeSubpath()
                context.fill(truck, with: .color(.secondary.opacity(0.6)))

                let flip: Double = mirrored ? -1 : 1
                let tilt = frame.roll * 1.5 * flip
                var deck = context
                deck.translateBy(x: center.x, y: center.y - 3)
                deck.rotate(by: .degrees(tilt))
                deck.fill(Path(roundedRect: CGRect(x: -width / 2, y: -3, width: width, height: 6), cornerRadius: 3),
                          with: .color(.accentColor))

                // The rider, standing on the deck and leaning with it. Faces the toe side (+x before mirroring).
                let unit = min((center.y - 6) / 3.4, 34)
                let body = frame.body
                var rider = deck
                rider.translateBy(x: 0, y: -3)
                rider.scaleBy(x: flip, y: 1)  // draw facing right, mirror for goofy
                func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * unit, y: -y * unit) }
                func dir(_ degrees: Double, _ length: Double, from a: CGPoint) -> CGPoint {
                    let r = degrees * .pi / 180
                    return CGPoint(x: a.x + sin(r) * length * unit, y: a.y - cos(r) * length * unit)
                }
                // Knees go forward (toward the toes) and hips back as the rider bends.
                let foot = p(0, 0)
                let knee = dir(12 + 38 * body.crouch, 0.9, from: foot)
                let hip = dir(-(18 + 52 * body.crouch), 0.9, from: knee)
                let shoulder = dir(8 + 14 * body.crouch, 0.95, from: hip)
                let head = dir(4, 0.32, from: shoulder)
                let hand = dir(110, 0.6, from: dir(170, 0.25, from: shoulder))

                let ink = GraphicsContext.Shading.color(.primary.opacity(0.8))
                let stroke = StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)
                var limbs = Path()
                limbs.move(to: foot)
                limbs.addLine(to: knee)
                limbs.addLine(to: hip)
                limbs.addLine(to: shoulder)
                limbs.move(to: shoulder)
                limbs.addLine(to: dir(170, 0.25, from: shoulder))
                limbs.addLine(to: hand)
                rider.stroke(limbs, with: ink, style: stroke)
                rider.fill(Path(ellipseIn: CGRect(x: head.x - 0.17 * unit, y: head.y - 0.17 * unit,
                                                  width: 0.34 * unit, height: 0.34 * unit)), with: ink)
                // The back leg steps down to the ground beside the board to push or brake.
                if body.backFootDown > 0 {
                    var leg = Path()
                    leg.move(to: hip)
                    leg.addLine(to: dir(150, 0.9, from: hip))
                    leg.addLine(to: CGPoint(x: width * 0.55, y: 3 + 14))
                    rider.stroke(leg, with: .color(.orange.opacity(body.backFootDown)), style: stroke)
                }
            }
            if showsLabels {
                HStack {
                    Text(mirrored ? "Toe" : "Heel")
                    Spacer()
                    Text("\(Int(abs(frame.roll).rounded()))°").monospacedDigit().bold()
                    Spacer()
                    Text(mirrored ? "Heel" : "Toe")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.bottom, 4)
            }
        }
    }
}

#Preview {
    List {
        ForEach(DrillSpec.Kind.allCases, id: \.self) { kind in
            Section(kind.rawValue) { DrillDemoView(kind: kind) }
        }
        Section("Steps") {
            ForEach(StepDemo.allCases, id: \.self) { step in
                StepDemoView(step: step)
            }
        }
    }
}
