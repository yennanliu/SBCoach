import Foundation
import Testing
@testable import SBCoachKit

@Test(arguments: DrillSpec.Kind.allCases)
func everyDrillHasADemo(kind: DrillSpec.Kind) {
    let demo = DrillDemo(kind: kind)
    #expect(demo.frames.count == Int(demo.duration * DrillDemo.rate))
    for frame in demo.frames {
        #expect(abs(frame.x) <= 1 + 1e-9 && abs(frame.y) <= 1 + 1e-9)
    }
    // The board leans into its turns: never a turn one way on the other edge.
    for frame in demo.frames where frame.roll != 0 {
        let next = demo.frame(at: frame.t + 1 / DrillDemo.rate)
        #expect((next.heading - frame.heading) * frame.roll >= -1e-9, "\(kind) at \(frame.t)")
    }
}

@Test func demoFramesLoop() {
    let demo = DrillDemo(kind: .sTurn)
    #expect(demo.frame(at: 0) == demo.frame(at: demo.duration))
    #expect(demo.frame(at: 1) == demo.frame(at: 1 + 3 * demo.duration))
}

@Test func sTurnDemoLinksTurnsOnBothEdges() {
    let rolls = DrillDemo(kind: .sTurn).frames.map(\.roll)
    #expect(rolls.max()! > 5 && rolls.min()! < -5)
}

@Test func standingDrillsStayInPlace() {
    #expect(DrillDemo(kind: .rocking).staysInPlace)
    #expect(!DrillDemo(kind: .sTurn).staysInPlace)
}

@Test func figure8DemoLoopsBothWaysAndCloses() {
    let demo = DrillDemo(kind: .figure8)
    let headings = demo.frames.map(\.heading)
    #expect(headings.max()! >= 300)
    let first = demo.frames.first!, last = demo.frames.last!
    #expect(hypot(first.x - last.x, first.y - last.y) < 0.05)
}

@Test func pivotDemoTurnsAboutAQuarter() {
    let turn = DrillDemo(kind: .pivot).frames.last!.heading
    #expect(turn > 70 && turn < 110)
}

@Test func radiusLadderDemoGetsTighter() {
    let demo = DrillDemo(kind: .radiusLadder)
    func swing(_ range: Range<Double>) -> Double {
        let rolls = demo.frames.filter { range.contains($0.t) }.map { abs($0.roll) }
        return rolls.max()!
    }
    #expect(swing(0..<3) < swing(3..<6) && swing(3..<6) < swing(6..<9))
}

@Test func linkedTurnsSwingEvenlyAroundStraightAhead() {
    for kind in [DrillSpec.Kind.sTurn, .edgeChange, .ticTac] {
        let headings = DrillDemo(kind: kind).frames.map(\.heading)
        #expect(abs(headings.max()! + headings.min()!) < 5, "\(kind): \(headings.min()!)…\(headings.max()!)")
    }
}

@Test(arguments: DrillSpec.Kind.allCases)
func phasesCoverTheWholeLoop(kind: DrillSpec.Kind) {
    let demo = DrillDemo(kind: kind)
    #expect(!demo.phases.isEmpty)
    #expect(demo.phases.first?.start == 0)
    #expect(abs((demo.phases.last?.end ?? 0) - demo.duration) < 1e-9)
    for (a, b) in zip(demo.phases, demo.phases.dropFirst()) {
        #expect(abs(a.end - b.start) < 1e-9, "\(kind): phases must follow each other")
    }
    for phase in demo.phases {
        #expect(!phase.title.zhTW.isEmpty && !phase.tip.zhTW.isEmpty && !phase.tip.en.isEmpty)
    }
    #expect(demo.phase(at: demo.duration + 0.01)?.index == 0, "phases loop with the animation")
}

@Test func riderBendsTheKneesAndLooksIntoTurns() {
    let demo = DrillDemo(kind: .sTurn)
    #expect(demo.frames.allSatisfy { $0.body.crouch > 0.2 }, "never standing up straight")
    // At the deepest part of each turn the eyes look into it…
    let peak = demo.frames.map { abs($0.roll) }.max()!
    for frame in demo.frames where abs(frame.roll) > 0.9 * peak {
        #expect(frame.body.look * frame.roll > 0, "at \(frame.t)")
    }
    // …and they move on to the next turn before the board does: the eyes switch sides first.
    func firstSwitch(_ values: [Double]) -> Int? { values.indices.dropLast().first { values[$0] * values[$0 + 1] < 0 } }
    let eyes = firstSwitch(demo.frames.map(\.body.look)), board = firstSwitch(demo.frames.map(\.roll))
    #expect(eyes != nil && board != nil && eyes! < board!)
    #expect(DrillDemo(step: .quietUpperBody).frames.allSatisfy { $0.body.twist == 0 })
    #expect(DrillDemo(step: .push).frames.contains { $0.body.backFootDown == 1 })
}

@Test func stanceDemoStandsStillAndBendsTheKnees() {
    let demo = DrillDemo(kind: .stance)
    #expect(demo.staysInPlace)
    #expect(demo.frames.first!.body.crouch < demo.frames.last!.body.crouch)
    #expect(demo.frames.allSatisfy { abs($0.roll) < 1 }, "the board stays level")
}
