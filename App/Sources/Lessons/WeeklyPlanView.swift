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
