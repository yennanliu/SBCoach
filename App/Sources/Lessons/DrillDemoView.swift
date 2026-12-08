import SBCoachKit
import SwiftUI

/// A looping animation of a drill: the board's path from above, and its edge angle from behind.
/// Mirrored for goofy riders; holds still with Reduce Motion on.
struct DrillDemoView: View {
    private let demo: DrillDemo

    init(kind: DrillSpec.Kind) {
        demo = DrillDemo(kind: kind)
    }

    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            // With Reduce Motion, show one moment a quarter of the way in: on an edge for most drills.
            let time = reduceMotion ? demo.duration / 4 : context.date.timeIntervalSince(start)
            let frame = demo.frame(at: time)
            HStack(spacing: 16) {
                panel("From above") {
                    TopView(demo: demo, frame: frame, mirrored: stance == .goofy)
                }
                panel("From behind") {
                    RearView(roll: frame.roll, mirrored: stance == .goofy)
                }
            }
        }
        .frame(height: 170)
        .onAppear { start = .now }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Demo animation"))
        .accessibilityIdentifier("drillDemo")
    }

    private func panel(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 6) {
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.tint.opacity(0.06), in: .rect(cornerRadius: 12))
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// The path seen from above, with the board moving along it.
private struct TopView: View {
    let demo: DrillDemo
    let frame: DrillDemo.Frame
    let mirrored: Bool

    var body: some View {
        Canvas { context, size in
            let inset = 22.0
            let side = min(size.width, size.height) - 2 * inset
            func point(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: size.width / 2 + (mirrored ? -x : x) * side / 2,
                        y: size.height / 2 - y * side / 2)
            }

            if !demo.staysInPlace {
                var path = Path()
                path.move(to: point(demo.frames[0].x, demo.frames[0].y))
                for f in demo.frames.dropFirst() { path.addLine(to: point(f.x, f.y)) }
                context.stroke(path, with: .color(.secondary.opacity(0.5)),
                               style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
            }

            // The board: nose up at heading 0, turning clockwise (right) for positive heading.
            var board = context
            board.translateBy(x: point(frame.x, frame.y).x, y: point(frame.x, frame.y).y)
            board.rotate(by: .degrees(mirrored ? -frame.heading : frame.heading))
            let deck = CGRect(x: -6, y: -18, width: 12, height: 36)
            board.fill(Path(roundedRect: deck, cornerRadius: 6), with: .color(.accentColor))
            board.fill(Path(ellipseIn: CGRect(x: -2.5, y: -16, width: 5, height: 5)), with: .color(.white))
        }
    }
}

/// The board seen from behind, tilting onto its toe or heel edge (angle shown 1.5× so it's easy to see).
private struct RearView: View {
    let roll: Double
    let mirrored: Bool

    var body: some View {
        VStack(spacing: 4) {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height * 0.6)
                // Ground.
                var ground = Path()
                ground.move(to: CGPoint(x: 8, y: center.y + 14))
                ground.addLine(to: CGPoint(x: size.width - 8, y: center.y + 14))
                context.stroke(ground, with: .color(.secondary.opacity(0.4)), lineWidth: 1)

                // Wheels and truck stay on the ground; only the deck tilts over them, like a real board.
                let width = min(size.width - 40, 110.0)
                for x in [-width / 2 + 10, width / 2 - 18] {
                    context.fill(Path(roundedRect: CGRect(x: center.x + x, y: center.y + 5, width: 8, height: 9), cornerRadius: 2),
                                 with: .color(.secondary))
                }
                var truck = Path()
                truck.move(to: CGPoint(x: center.x, y: center.y - 14))
                truck.addLine(to: CGPoint(x: center.x - 10, y: center.y + 9))
                truck.addLine(to: CGPoint(x: center.x + 10, y: center.y + 9))
                truck.closeSubpath()
                context.fill(truck, with: .color(.secondary.opacity(0.6)))

                var deck = context
                deck.translateBy(x: center.x, y: center.y - 16)
                deck.rotate(by: .degrees((mirrored ? -roll : roll) * 1.5))
                deck.fill(Path(roundedRect: CGRect(x: -width / 2, y: -3, width: width, height: 6), cornerRadius: 3),
                          with: .color(.accentColor))
            }
            HStack {
                Text(mirrored ? "Toe" : "Heel")
                Spacer()
                Text("\(Int(abs(roll).rounded()))°").monospacedDigit().bold()
                Spacer()
                Text(mirrored ? "Heel" : "Toe")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.bottom, 6)
        }
    }
}

#Preview {
    List {
        ForEach(DrillSpec.Kind.allCases, id: \.self) { kind in
            Section(kind.rawValue) { DrillDemoView(kind: kind) }
        }
    }
}
