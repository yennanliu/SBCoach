import SBCoachKit
import SwiftUI

/// The 4-week program on the weekly plan: one row per week.
struct ProgramSection: View {
    private let program = FourWeekProgram.bundled

    var body: some View {
        Section {
            ForEach(program.weeks) { week in
                NavigationLink {
                    ProgramWeekView(week: week)
                } label: {
                    HStack(spacing: 12) {
                        Text("W\(week.number)")
                            .font(.callout.monospacedDigit().bold())
                            .foregroundStyle(.tint)
                            .frame(width: 36, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(week.title.current)
                            Text(week.focus.current).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityIdentifier("programWeek-\(week.number)")
            }
        } header: {
            Text("4-week program")
        } footer: {
            Text("Move on when you meet a week's success criteria. Each session above fits inside any week.")
        }
    }
}

/// One week: its exercises with steps and notes, the lessons that train them, and when the week is done.
struct ProgramWeekView: View {
    let week: FourWeekProgram.Week
    private let catalog = LessonCatalog.bundled

    var body: some View {
        List {
            Section {
                Text(week.focus.current)
            }
            ForEach(week.exercises, id: \.self) { exercise in
                Section {
                    ForEach(Array(exercise.steps.current.enumerated()), id: \.offset) { step, text in
                        Label {
                            Text(text)
                        } icon: {
                            Text("\(step + 1)").font(.callout.monospacedDigit().bold()).foregroundStyle(.tint)
                        }
                    }
                    if let note = exercise.note {
                        Label(note.current, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                    ForEach(exercise.lessonIds, id: \.self) { id in
                        if let lesson = catalog.lesson(id: id) {
                            NavigationLink {
                                LessonDetailView(lesson: lesson)
                            } label: {
                                Label("\(lesson.id) · \(lesson.title.current)", systemImage: "book")
                            }
                        }
                    }
                } header: {
                    Text(exercise.title.current)  // titles carry their letter ("A · …")
                }
            }
            if !week.success.current.isEmpty {
                Section("Success criteria") {
                    ForEach(week.success.current, id: \.self) { item in
                        Label(item, systemImage: "checkmark.seal")
                    }
                }
            }
        }
        .navigationTitle(Text("Week \(week.number): \(week.title.current)"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
