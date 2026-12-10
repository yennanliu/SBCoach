import Foundation
import Testing
@testable import SBCoachKit

@Test func oppositeEdges() {
    #expect(BoardEdge.toe.opposite == .heel)
    #expect(BoardEdge.heel.opposite == .toe)
    #expect(BoardEdge.flat.opposite == .flat)
    for edge in BoardEdge.allCases { #expect(edge.opposite.opposite == edge) }
}

/// Every kind of drill explains its goal in both languages, with no placeholder left over.
@Test(arguments: DrillSpec.Kind.allCases)
func everyDrillKindHasAGoal(kind: DrillSpec.Kind) {
    for spec in [DrillSpec(kind: kind), DrillSpec(kind: kind, reps: 3, seconds: 7.5, toleranceDeg: 4, bothEdges: true, noFootDown: true)] {
        for language in Language.allCases {
            let goal = spec.goal[language]
            #expect(!goal.isEmpty, "\(kind) \(language)")
            #expect(!goal.contains("nil") && !goal.contains("Optional("), "\(kind) \(language): \(goal)")
        }
    }
}

@Test func drillGoalsUseTheirNumbers() {
    // Numbers follow the device's regional format (7.5 or 7,5), whatever the content language.
    let seven = 7.5.formatted(.number.precision(.fractionLength(0...1)))
    #expect(DrillSpec(kind: .steady, seconds: 7.5, toleranceDeg: 4).goal.en == "Keep the board level (within ±4°) for \(seven) s.")
    #expect(DrillSpec(kind: .edgeHold, seconds: 2).goal.en == "Hold one edge for 2 s.")
    #expect(DrillSpec(kind: .edgeHold, seconds: 2, bothEdges: true).goal.en.hasPrefix("Hold the toe edge, then the heel edge"))
    #expect(DrillSpec(kind: .cTurn, reps: 3).goal.en == "Make 3 complete turns (90°+) on one edge.")
    #expect(DrillSpec(kind: .sTurn, reps: 10, noFootDown: true).goal.en.contains("without pushing"))
    #expect(!DrillSpec(kind: .sTurn, reps: 4).goal.en.contains("without pushing"))
    #expect(DrillSpec(kind: .rocking, reps: 10).goal.zhTW == "前後刃來回搖擺 10 次。")
}

@Test func localizedListPicksTheLanguage() throws {
    let list = LocalizedList(en: ["a", "b"], zhTW: ["甲"])
    #expect(list[.en] == ["a", "b"])
    #expect(list[.zhTW] == ["甲"])
    #expect(LocalizedList.empty[.en].isEmpty && LocalizedList.empty[.zhTW].isEmpty)
    let decoded = try JSONDecoder().decode(LocalizedList.self, from: Data(#"{"en":["x"],"zh-TW":["乙"]}"#.utf8))
    #expect(decoded == LocalizedList(en: ["x"], zhTW: ["乙"]))
    #expect(try JSONDecoder().decode(LocalizedList.self, from: JSONEncoder().encode(list)) == list)
}

@Test func languagesMapToTheAppLocalizations() {
    // Must match CFBundleLocalizations in project.yml and the languages of Localizable.xcstrings.
    #expect(Language.en.localeIdentifier == "en")
    #expect(Language.zhTW.localeIdentifier == "zh-Hant")
    #expect(Language(rawValue: "zh-TW") == .zhTW)
}

@Test func bundledResourcesLoad() {
    // These are fatalError() on a broken file: a test run catches a bad JSON edit before the app does.
    #expect(!LessonCatalog.bundled.lessons.isEmpty)
    #expect(!SnowGuide.bundled.transfers.en.isEmpty)
    #expect(FourWeekProgram.bundled.weeks.map(\.number) == [1, 2, 3, 4])
    for board in BoardType.allCases {
        for mount in MountMode.allCases {
            let p = BoardProfiles.bundled.profile(board: board, mount: mount)
            #expect(p.edgeExitDeg < p.edgeEnterDeg, "\(board) \(mount): hysteresis needs exit < enter")
            #expect(p.edgeEnterDeg < p.targetPeakDeg, "\(board) \(mount)")
            #expect(p.edgeChangeMinSec < p.edgeChangeMaxSec, "\(board) \(mount)")
            #expect(p.debounceSec > 0, "\(board) \(mount)")
        }
    }
}
