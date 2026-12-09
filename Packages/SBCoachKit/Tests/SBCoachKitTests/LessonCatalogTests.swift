import Foundation
import Testing
@testable import SBCoachKit

@Suite struct LessonCatalogTests {
    let catalog = LessonCatalog.bundled

    @Test func containsThePlannedLessonsInOrder() {
        #expect(catalog.lessons.map(\.id) == ["A0", "A1", "A2", "A3", "A4", "A5", "A6", "A7", "B1", "B2", "B3", "B4", "B5", "B6", "B11", "B9", "B10", "B12", "B13", "B14"])
        #expect(catalog.lessons(in: .skateboard).count == 8)
        #expect(catalog.lessons(in: .snowboard).count == 12)
    }

    @Test(arguments: LessonCatalog.bundled.lessons)
    func everyLessonIsFullyTranslated(lesson: Lesson) {
        for language in Language.allCases {
            #expect(!lesson.title[language].isEmpty)
            #expect(!lesson.summary[language].isEmpty)
            #expect(!lesson.searchQuery[language].isEmpty)
            #expect(!lesson.steps[language].isEmpty)
        }
        #expect(lesson.steps.en.count == lesson.steps.zhTW.count, "\(lesson.id) steps differ between languages")
        #expect(lesson.commonMistakes.en.count == lesson.commonMistakes.zhTW.count)
        #expect(lesson.tips.en.count == lesson.tips.zhTW.count, "\(lesson.id) tips differ between languages")
    }

    @Test func drillsMatchThePlan() {
        let kinds = Dictionary(uniqueKeysWithValues: catalog.lessons.map { ($0.id, $0.drill?.kind) })
        #expect(kinds["A0"] == .some(nil))
        #expect(kinds["A2"] == .steady)
        #expect(kinds["B4"] == .edgeChange)
        #expect(kinds["B5"] == .cTurn)
        #expect(kinds["B6"] == .sTurn)
        #expect(catalog.lesson(id: "B6")?.drill?.reps == 4)
        #expect(kinds["B9"] == .radiusLadder)
        #expect(kinds["A7"] == .ticTac)
        #expect(kinds["B10"] == .figure8)
        #expect(catalog.lesson(id: "A7")?.isOptional == true && catalog.lesson(id: "B10")?.isOptional == true)
        #expect(catalog.lesson(id: "B9")?.isOptional == true, "B9 is extra practice and never blocks")
        let graduation = catalog.lesson(id: "B11")
        #expect(graduation?.drill == DrillSpec(kind: .sTurn, reps: 10, noFootDown: true))
        #expect(graduation?.isOptional == false, "B11 is the graduation drill (plan R5)")
        #expect(catalog.lesson(id: "B1")?.drill == DrillSpec(kind: .stance, seconds: 10), "the basic stance is checked by the phone")
        for id in ["B12", "B13", "B14"] {
            #expect(catalog.lesson(id: id)?.isOptional == true, "\(id): week 4 extras never block")
        }
    }

    @Test func sTurnLessonsTeachFeetStillAndCommonMistakes() {
        for id in ["B1", "B3", "B6"] {
            #expect(catalog.lesson(id: id)?.tips.en.isEmpty == false, "\(id) should have tips")
        }
        #expect(catalog.lesson(id: "A0")?.tips == .empty, "lessons without tips decode to empty")
        #expect((catalog.lesson(id: "B6")?.commonMistakes.en.count ?? 0) >= 6)
    }

    @Test func snowGuideIsFullyTranslated() {
        let guide = SnowGuide.bundled
        for list in [guide.transfers, guide.doesNotTransfer, guide.firstDayOnSnow] {
            #expect(!list.en.isEmpty)
            #expect(list.en.count == list.zhTW.count)
        }
    }

    @Test func filmingGuideIsFullyTranslated() {
        let guide = FilmingGuide.bundled
        #expect(!guide.setup.en.isEmpty && guide.setup.en.count == guide.setup.zhTW.count)
        #expect(!guide.front.isEmpty && !guide.side.isEmpty)
        for check in guide.front + guide.side {
            for text in [check.title, check.good, check.fix] {
                #expect(!text.en.isEmpty && !text.zhTW.isEmpty)
            }
        }
    }

    @Test func searchURLEncodesQuery() {
        let url = catalog.lesson(id: "B4")!.searchURL(.zhTW).absoluteString
        #expect(url.hasPrefix("https://www.youtube.com/results?search_query="))
        #expect(!url.contains(" "))
    }

    @Test func embedURLUsesPrivacyEnhancedHost() {
        let video = Video(youtubeId: "abc123", startSec: 30, channel: "X", checkedAt: "2026-12-15")
        #expect(video.embedURL.absoluteString == "https://www.youtube-nocookie.com/embed/abc123?playsinline=1&rel=0&start=30")
    }

    @Test func nextLessonFollowsCatalogOrder() {
        #expect(catalog.next(after: "A6")?.id == "A7")
        #expect(catalog.next(after: "A7")?.id == "B1")
        #expect(catalog.next(after: "B6")?.id == "B11")
        #expect(catalog.next(after: "B11")?.id == "B9")
        #expect(catalog.next(after: "B9")?.id == "B10")
        #expect(catalog.next(after: "B10")?.id == "B12")
        #expect(catalog.next(after: "B14") == nil)
    }
}

@Suite struct LessonProgressTests {
    let catalog = LessonCatalog.bundled
    let day = Date(timeIntervalSince1970: 1_800_000_000)

    func attempt(_ id: String, _ passed: Bool, minutes: Double) -> AttemptOutcome {
        AttemptOutcome(lessonId: id, date: day.addingTimeInterval(minutes * 60), passed: passed)
    }

    @Test func onlyFirstLessonUnlockedAtStart() {
        let progress = LessonProgress(catalog: catalog, attempts: [])
        #expect(progress.isUnlocked(catalog.lessons[0]))
        #expect(!progress.isUnlocked(catalog.lessons[1]))
        #expect(progress.current?.id == "A0")
    }

    @Test func lessonWithoutDrillPassesWhenMarkedDone() {
        let progress = LessonProgress(catalog: catalog, attempts: [attempt("A0", true, minutes: 0)])
        #expect(progress.isPassed(catalog.lesson(id: "A0")!))
        #expect(progress.isUnlocked(catalog.lesson(id: "A1")!))
    }

    @Test func drillNeedsTwoOfLastThree() {
        let a2 = catalog.lesson(id: "A2")!
        let one = LessonProgress(catalog: catalog, attempts: [attempt("A2", true, minutes: 0)])
        #expect(!one.isPassed(a2))

        let two = LessonProgress(catalog: catalog, attempts: [
            attempt("A2", true, minutes: 0), attempt("A2", false, minutes: 1), attempt("A2", true, minutes: 2),
        ])
        #expect(two.isPassed(a2))

        // Old passes outside the last three don't count.
        let stale = LessonProgress(catalog: catalog, attempts: [
            attempt("A2", true, minutes: 0), attempt("A2", true, minutes: 1),
            attempt("A2", false, minutes: 2), attempt("A2", false, minutes: 3), attempt("A2", true, minutes: 4),
        ])
        #expect(!stale.isPassed(a2))
    }

    @Test func optionalLessonDoesNotBlock() {
        let passes = ["A0", "A1", "A4"].map { attempt($0, true, minutes: 0) }
            + ["A2", "A3", "A5"].flatMap { [attempt($0, true, minutes: 1), attempt($0, true, minutes: 2)] }
        let progress = LessonProgress(catalog: catalog, attempts: passes)
        #expect(progress.isUnlocked(catalog.lesson(id: "B1")!))
        #expect(progress.current?.id == "B1")
    }
}

@Test func drillGoalsReadNaturally() {
    let catalog = LessonCatalog.bundled
    #expect(catalog.lesson(id: "A2")?.drill?.goal.en == "Keep the board level (within ±3°) for 20 s.")
    #expect(catalog.lesson(id: "B4")?.drill?.goal.zhTW == "完成 6 次平順的換刃。")
    #expect(catalog.lesson(id: "B5")?.drill?.goal.en == "Make a complete turn (90°+) on one edge.")
}

/// Every step has its own animation, and the 4-week program points at real lessons.
@Suite struct StepDemoAndProgramTests {
    let catalog = LessonCatalog.bundled

    @Test func everyStepHasADemo() {
        for lesson in catalog.lessons {
            #expect(lesson.stepDemos.count == lesson.steps.en.count, "\(lesson.id)")
            #expect(lesson.steps.en.count == lesson.steps.zhTW.count, "\(lesson.id)")
        }
    }

    @Test(arguments: StepDemo.allCases)
    func everyStepDemoAnimates(step: StepDemo) {
        let demo = DrillDemo(step: step)
        #expect(demo.frames.count == Int(demo.duration * DrillDemo.rate))
        #expect(demo.phases.isEmpty, "step demos are captioned by the step itself")
    }

    @Test func iconStepsAreTheNonMovingOnes() {
        let icons = StepDemo.allCases.filter { $0.symbol != nil }
        #expect(Set(icons) == [.gear, .flatGround, .scanGround, .fall, .noPhone, .findStance, .marks])
    }

    @Test func programHasFourWeeksOfRealLessons() {
        let program = FourWeekProgram.bundled
        #expect(program.weeks.map(\.number) == [1, 2, 3, 4])
        for week in program.weeks {
            #expect(!week.exercises.isEmpty)
            #expect(week.success.en.count == week.success.zhTW.count)
            for exercise in week.exercises {
                #expect(exercise.steps.en.count == exercise.steps.zhTW.count, "week \(week.number): \(exercise.title.en)")
                #expect(!exercise.title.zhTW.isEmpty && (exercise.note.map { !$0.zhTW.isEmpty } ?? true))
                for id in exercise.lessonIds {
                    #expect(catalog.lesson(id: id) != nil, "week \(week.number) links to \(id)")
                }
            }
        }
        #expect(program.weeks[2].success.en.count == 4, "week 3 has its success criteria")
        #expect(program.lessonIds(week: 4) == ["B12", "B13", "B14"])
        #expect(program.lessonIds(week: 2) == ["B3", "B5", "B10"], "no repeats")
        #expect(program.lessonIds(week: 3) == ["B6", "B11", "B9", "B10"], "week 3 ends with the no-foot-down graduation")
    }
}
