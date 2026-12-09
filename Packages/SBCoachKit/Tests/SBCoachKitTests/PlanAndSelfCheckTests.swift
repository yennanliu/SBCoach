import Foundation
import Testing
@testable import SBCoachKit

@Suite struct TrainingPlanTests {
    let plan = TrainingPlan.weekly

    @Test func threeSessionsOfAboutHalfAnHour() {
        #expect(plan.sessionsPerWeek == 3)
        for session in plan.sessions {
            #expect((30...40).contains(session.minutes), "session \(session.id) is \(session.minutes) min")
        }
        #expect(plan.timeSplit.map(\.percent).reduce(0, +) == 100)
    }

    @Test func blocksLinkToRealLessons() {
        for block in plan.sessions.flatMap(\.blocks) {
            #expect(!block.text.en.isEmpty && !block.text.zhTW.isEmpty)
            if let id = block.lessonId {
                #expect(LessonCatalog.bundled.lesson(id: id) != nil, "unknown lesson \(id)")
            }
        }
    }

    @Test func remindersOnMondayWednesdayFriday() {
        let reminders = plan.reminders(minutesAfterMidnight: 18 * 60 + 30)
        #expect(reminders.map(\.weekday) == [2, 4, 6])
        #expect(reminders.allSatisfy { $0.hour == 18 && $0.minute == 30 })
        #expect(Set(reminders.map(\.id)).count == 3, "ids must be unique so each reminder replaces its own")
        #expect(reminders[0].body.en == "Day 1 · Balance & weight shift · 35 min")
        #expect(reminders[0].body.zhTW.hasPrefix("Day 1 · 平衡與重心轉移"))
        #expect(plan.reminders(minutesAfterMidnight: 9999).first?.hour == 23, "out-of-range times are clamped")
    }

    @Test func countsPracticeDaysInTheCurrentWeek() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2  // Monday
        func day(_ d: Int, _ hour: Int = 10) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
        }
        let now = day(10)  // Thursday
        let dates = [day(7), day(7, 18), day(9), day(6), day(14)]  // Mon twice, Wed, previous Sun, next Mon
        #expect(TrainingPlan.sessionsThisWeek(dates, now: now, calendar: calendar) == 2)
        #expect(TrainingPlan.sessionsThisWeek([], now: now, calendar: calendar) == 0)
    }
}

@Suite struct SelfCheckTests {
    @Test func everyItemIsTranslated() {
        for item in SelfCheckItem.allCases {
            #expect(!item.text.en.isEmpty && !item.text.zhTW.isEmpty)
        }
    }

    @Test func phoneJudgesArcsAndLinkedTurnsFromAnSTurnRun() throws {
        let even = DrillEvaluator.evaluate(DrillSpec(kind: .sTurn, reps: 4), try analyze(sTurns(count: 6, seconds: [2])))
        #expect(SelfCheckItem.evenArcs.phoneVerdict(even) == true)
        #expect(SelfCheckItem.linkedTurns.phoneVerdict(even) == true)

        let lopsided = DrillEvaluator.evaluate(DrillSpec(kind: .sTurn, reps: 4),
                                               try analyze(sTurns(count: 3, seconds: [2], heel: -7, toe: 15)))
        #expect(SelfCheckItem.evenArcs.phoneVerdict(lopsided) == false)
        #expect(SelfCheckItem.linkedTurns.phoneVerdict(lopsided) == false)
        #expect(SelfCheckItem.variedRadius.phoneVerdict(lopsided) == nil, "an S-turn run doesn't measure turn sizes")
    }

    @Test func aPassedSTurnRunAlwaysCountsAsLinked() throws {
        // The app stops a run as soon as it passes, so a pass may have exactly the required 4 turns.
        let result = DrillEvaluator.evaluate(DrillSpec(kind: .sTurn, reps: 4), try analyze(sTurns(count: 4, seconds: [2])))
        #expect(result.passed)
        #expect(SelfCheckItem.linkedTurns.phoneVerdict(result) == true)
    }

    @Test func phoneJudgesFootDownOnlyOnB11() throws {
        let b11 = DrillSpec(kind: .sTurn, reps: 8, noFootDown: true)
        let pushAt5s = { (t: Double) in t >= 5.4 && t < 5.8 ? 0.3 * sin((t - 5.4) / 0.4 * .pi) : 0 }
        let clean = DrillEvaluator.evaluate(b11, try analyze(sTurns(count: 10, seconds: [2]), along: { _ in 0 }))
        #expect(SelfCheckItem.noFootDown.phoneVerdict(clean) == true)
        // A push while the board is flat, between the second and third turn.
        var pieces = Array(sTurns(count: 2, seconds: [2]).dropLast()) + [Piece(duration: 1, roll: 0)]
        pieces += Array(sTurns(count: 9, seconds: [2]).dropFirst(1))
        let pushed = DrillEvaluator.evaluate(b11, try analyze(pieces, along: pushAt5s))
        #expect(SelfCheckItem.noFootDown.phoneVerdict(pushed) == false)
        // Without acceleration the phone doesn't know.
        let unknown = DrillEvaluator.evaluate(b11, try analyze(sTurns(count: 10, seconds: [2])))
        #expect(SelfCheckItem.noFootDown.phoneVerdict(unknown) == nil)
    }

    @Test func phoneCannotJudgeBodyPosition() throws {
        let result = DrillEvaluator.evaluate(DrillSpec(kind: .sTurn, reps: 4), try analyze(sTurns(count: 6, seconds: [2])))
        for item in [SelfCheckItem.kneesSoft, .turnByWeight, .noFootDown, .quietShoulders, .eyesAhead] {
            #expect(item.phoneVerdict(result) == nil)
        }
    }
}
