import Foundation
import Testing
@testable import SBCoachKit

@Test func headingPathDrawsAQuarterCircle() {
    // 90° turn over 2 s at unit speed: ends right of and above the start.
    let samples = (0...200).map { i in
        BoardSample(t: Double(i) / 100, roll: 0, yawRate: 45, heading: 45 * Double(i) / 100)
    }
    let path = HeadingPath.points(samples, step: 10)
    let end = path.last!
    #expect(path.first == HeadingPath.Point(t: 0, x: 0, y: 0))
    #expect(abs(end.x - 4 / .pi) < 0.02)
    #expect(abs(end.y - 4 / .pi) < 0.02)
}

@Test func recordingLongEnoughForEachDrill() {
    for lesson in LessonCatalog.bundled.lessons {
        guard let drill = lesson.drill else { continue }
        #expect(drill.recordingSeconds >= (drill.seconds ?? 0) + 5, "\(lesson.id)")
    }
    #expect([1, 2, 3, 4, 5].every(2) == [1, 3, 5])
}
