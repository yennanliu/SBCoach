import SBCoachKit
import SwiftData
import SwiftUI

/// Three sessions a week for snowboard S-turns, with this week's progress.
struct WeeklyPlanView: View {
    @Query private var attempts: [AttemptRecord]
    private let plan = TrainingPlan.weekly
    private let catalog = LessonCatalog.bundled

    var body: some View {
        let done = TrainingPlan.sessionsThisWeek(attempts.map(\.date))
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("This week: \(min(done, plan.sessionsPerWeek)) of \(plan.sessionsPerWeek) sessions")
                        .font(.headline)
                    ProgressView(value: Double(min(done, plan.sessionsPerWeek)), total: Double(plan.sessionsPerWeek))
                }
                .padding(.vertical, 4)
            } footer: {
                Text("A session is any day you practice. Rest a day between sessions.")
            }

            ProgramSection()

            RemindersSection()

            ForEach(plan.sessions) { session in
                Section {
                    ForEach(session.blocks, id: \.self) { block in
                        BlockRow(block: block, lesson: block.lessonId.flatMap(catalog.lesson(id:)))
                    }
                } header: {
                    HStack {
                        Text(session.title.current)
                        Spacer()
                        Text("\(session.minutes) min").monospacedDigit()
                    }
                }
            }

            Section {
                ForEach(plan.timeSplit, id: \.self) { share in
                    LabeledContent(share.text.current) {
                        Text("\(share.percent)%").monospacedDigit()
                    }
                }
            } header: {
                Text("Where your time goes")
            } footer: {
                Text("Skip skateboard tricks: carving, S-turns and weight shift train your snowboard turns best.")
            }
        }
        .navigationTitle("Weekly plan")
    }
}

/// Opt-in reminders on session days (Monday, Wednesday, Friday).
private struct RemindersSection: View {
    @AppStorage(SettingsKey.reminders) private var enabled = false
    @AppStorage(SettingsKey.reminderMinutes) private var minutes = 18 * 60
    @State private var denied = false

    var body: some View {
        Section {
            Toggle("Remind me to practice", isOn: Binding(get: { enabled }, set: toggle))
            if enabled {
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
            }
        } footer: {
            Text(denied
                 ? "Notifications are off for SBCoach. Turn them on in the Settings app to get reminders."
                 : "On Monday, Wednesday and Friday, with that day's session.")
        }
    }

    private func toggle(_ on: Bool) {
        enabled = on
        guard on else { PracticeReminders.disable(); return }
        Task {
            let ok = await PracticeReminders.enable(minutesAfterMidnight: minutes)
            denied = !ok
            if !ok { enabled = false }
        }
    }

    /// The stored minutes as a `Date` today, for the picker; changes reschedule the reminders.
    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (parts.hour ?? 18) * 60 + (parts.minute ?? 0)
            Task { await PracticeReminders.schedule(minutesAfterMidnight: minutes) }
        }
    }
}

private struct BlockRow: View {
    let block: TrainingPlan.Block
    let lesson: Lesson?

    var body: some View {
        if let lesson {
            NavigationLink {
                LessonDetailView(lesson: lesson)
            } label: {
                // Just the id when the block already has the lesson's name.
                content(detail: block.text.current == lesson.title.current ? lesson.id : "\(lesson.id) · \(lesson.title.current)")
            }
        } else {
            content(detail: nil)
        }
    }

    private func content(detail: String?) -> some View {
        HStack(spacing: 12) {
            Text("\(block.minutes)′")
                .font(.callout.monospacedDigit().bold())
                .foregroundStyle(.tint)
                .frame(width: 36, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.text.current)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
