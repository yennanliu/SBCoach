import SBCoachKit
import SwiftData
import SwiftUI

struct LessonListView: View {
    @Query private var attempts: [AttemptRecord]
    private let catalog = LessonCatalog.bundled

    var body: some View {
        let progress = LessonProgress(catalog: catalog, attempts: attempts.map(\.outcome))
        List {
            Section {
                NavigationLink {
                    WeeklyPlanView()
                } label: {
                    Label("Weekly plan", systemImage: "calendar")
                }
            }
            ForEach(Lesson.Track.allCases, id: \.self) { track in
                Section(track.title) {
                    if track == .snowboard {
                        NavigationLink {
                            SnowGuideView()
                        } label: {
                            Label("What transfers to snow", systemImage: "snowflake")
                        }
                        NavigationLink {
                            FilmingGuideView()
                        } label: {
                            Label("Film yourself", systemImage: "video")
                        }
                    }
                    ForEach(catalog.lessons(in: track)) { lesson in
                        let unlocked = progress.isUnlocked(lesson) || DebugOptions.unlockAll
                        NavigationLink(value: lesson) {
                            LessonRow(lesson: lesson, passed: progress.isPassed(lesson), unlocked: unlocked)
                        }
                        .disabled(!unlocked)
                    }
                }
            }
        }
        .navigationTitle("Lessons")
        .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
    }
}

private struct LessonRow: View {
    let lesson: Lesson
    let passed: Bool
    let unlocked: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(lesson.id)
                .font(.caption.monospaced().bold())
                .frame(width: 32, height: 32)
                .background(.tint.opacity(unlocked ? 0.15 : 0.05), in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title.current).font(.headline)
                Text(lesson.summary.current).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            statusIcon
        }
        .opacity(unlocked ? 1 : 0.5)
    }

    @ViewBuilder private var statusIcon: some View {
        if passed {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                .accessibilityLabel("Passed")
        } else if !unlocked {
            Image(systemName: "lock.fill").foregroundStyle(.secondary)
                .accessibilityLabel("Locked")
        }
    }
}

extension Lesson.Track {
    var title: LocalizedStringKey {
        switch self {
        case .skateboard: "Part A · Skateboard basics"
        case .snowboard: "Part B · Snowboard on a skateboard"
        }
    }
}
