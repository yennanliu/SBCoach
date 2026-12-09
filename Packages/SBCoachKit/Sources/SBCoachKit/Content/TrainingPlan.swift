import Foundation

/// A weekly skateboard plan for snowboard S-turns: 3 sessions of about 35 minutes (from issue #8).
public struct TrainingPlan: Sendable {
    /// One part of a session: some minutes on one thing, linked to a lesson when there is one.
    public struct Block: Hashable, Sendable {
        public let minutes: Int
        public let text: LocalizedText
        public let lessonId: String?
    }

    public struct Session: Identifiable, Hashable, Sendable {
        public let id: Int
        public let title: LocalizedText
        public let blocks: [Block]
        public var minutes: Int { blocks.map(\.minutes).reduce(0, +) }
    }

    /// How the practice time should be shared out, in percent.
    public struct Share: Hashable, Sendable {
        public let text: LocalizedText
        public let percent: Int
    }

    public let sessions: [Session]
    public let timeSplit: [Share]
    public var sessionsPerWeek: Int { sessions.count }

    /// Practice days in the calendar week that contains `now`: several runs on one day count as one session.
    public static func sessionsThisWeek(_ dates: [Date], now: Date = .now, calendar: Calendar = .current) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return Set(dates.filter { week.contains($0) }.map { calendar.startOfDay(for: $0) }).count
    }

    /// A repeating weekly reminder for one session.
    public struct Reminder: Hashable, Sendable {
        /// Stable id, so rescheduling replaces the old reminder.
        public let id: String
        /// `Calendar` weekday: 1 = Sunday, 2 = Monday, …
        public let weekday: Int
        public let hour: Int
        public let minute: Int
        public let title: LocalizedText
        public let body: LocalizedText
    }

    /// Session days: Monday, Wednesday and Friday, so there is a rest day between sessions.
    public static let sessionWeekdays = [2, 4, 6]

    /// One reminder per session, on its weekday, at `minutesAfterMidnight` local time.
    public func reminders(minutesAfterMidnight: Int) -> [Reminder] {
        let time = min(max(minutesAfterMidnight, 0), 24 * 60 - 1)
        return zip(sessions, Self.sessionWeekdays).map { session, weekday in
            Reminder(id: "practice-\(session.id)", weekday: weekday, hour: time / 60, minute: time % 60,
                     title: LocalizedText(en: "Time to practice", zhTW: "練習時間到了"),
                     body: LocalizedText(en: "\(session.title.en) · \(session.minutes) min",
                                         zhTW: "\(session.title.zhTW) · \(session.minutes) 分鐘"))
        }
    }

    public static let weekly = TrainingPlan(
        sessions: [
            Session(id: 1, title: LocalizedText(en: "Day 1 · Balance & weight shift", zhTW: "Day 1 · 平衡與重心轉移"), blocks: [
                Block(minutes: 5, text: LocalizedText(en: "Snowboard stance", zhTW: "單板站姿"), lessonId: "B1"),
                Block(minutes: 10, text: LocalizedText(en: "Heel ↔ toe weight shift", zhTW: "前後刃重心轉移"), lessonId: "B2"),
                Block(minutes: 10, text: LocalizedText(en: "Glide on one edge", zhTW: "單刃滑行"), lessonId: "B3"),
                Block(minutes: 10, text: LocalizedText(en: "Slow carving", zhTW: "低速 carving"), lessonId: "B5"),
            ]),
            Session(id: 2, title: LocalizedText(en: "Day 2 · Carving & S-turns", zhTW: "Day 2 · Carving 與 S 轉"), blocks: [
                Block(minutes: 5, text: LocalizedText(en: "Warm up: easy glides", zhTW: "暖身：輕鬆滑行"), lessonId: nil),
                Block(minutes: 10, text: LocalizedText(en: "C-turns on both edges", zhTW: "前後刃 C 字轉"), lessonId: "B5"),
                Block(minutes: 10, text: LocalizedText(en: "Figure 8", zhTW: "8 字形"), lessonId: "B10"),
                Block(minutes: 10, text: LocalizedText(en: "Linked S-turns", zhTW: "連續 S 轉"), lessonId: "B6"),
            ]),
            Session(id: 3, title: LocalizedText(en: "Day 3 · Control & consistency", zhTW: "Day 3 · 控制與穩定"), blocks: [
                Block(minutes: 5, text: LocalizedText(en: "Warm up: easy glides", zhTW: "暖身：輕鬆滑行"), lessonId: nil),
                Block(minutes: 10, text: LocalizedText(en: "Wide carving", zhTW: "大弧線 carving"), lessonId: "B5"),
                Block(minutes: 10, text: LocalizedText(en: "Different turn sizes", zhTW: "不同轉彎半徑"), lessonId: "B9"),
                Block(minutes: 10, text: LocalizedText(en: "Linked S-turns, no foot down", zhTW: "連續 S 轉，不踩地"), lessonId: "B11"),
            ]),
        ],
        timeSplit: [
            Share(text: LocalizedText(en: "Carving", zhTW: "Carving"), percent: 35),
            Share(text: LocalizedText(en: "S-turns and figure 8", zhTW: "S 轉與 8 字"), percent: 30),
            Share(text: LocalizedText(en: "Weight shift", zhTW: "重心轉移"), percent: 20),
            Share(text: LocalizedText(en: "Stance", zhTW: "站姿"), percent: 15),
        ])
}
