import SBCoachKit
import SwiftData
import SwiftUI

/// The first tab: what to practise next, this week's sessions, the last run and shortcuts to the guides.
struct HomeView: View {
    @Query(sort: \AttemptRecord.date, order: .reverse) private var attempts: [AttemptRecord]
    private let catalog = LessonCatalog.bundled
    private let plan = TrainingPlan.weekly

    var body: some View {
        let progress = LessonProgress(catalog: catalog, attempts: attempts.map(\.outcome))
        let sessions = min(TrainingPlan.sessionsThisWeek(attempts.map(\.date)), plan.sessionsPerWeek)
        List {
            Section("Up next") {
                if let lesson = progress.current {
                    NavigationLink(value: lesson) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(lesson.id) · \(lesson.title.current)").font(.headline)
                            Text(lesson.summary.current).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    Label("Every lesson passed. Keep linking those turns!", systemImage: "trophy.fill")
                }
            }

            Section {
                NavigationLink {
                    WeeklyPlanView()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("This week: \(sessions) of \(plan.sessionsPerWeek) sessions")
                        ProgressView(value: Double(sessions), total: Double(plan.sessionsPerWeek))
                    }
                    .padding(.vertical, 4)
                }
                if let last = attempts.first, let lesson = catalog.lesson(id: last.lessonId) {
                    NavigationLink(value: lesson) {
                        LabeledContent {
                            if let score = last.score { Text("\(score) / 100") } else { Text("Marked as done") }
                        } label: {
                            Text("Last: \(lesson.id) · \(lesson.title.current)")
                            Text(last.date, format: .dateTime.month().day().hour().minute())
                        }
                    }
                }
            } header: {
                Text("Your practice")
            }

            Section("Guides") {
                NavigationLink { WeeklyPlanView() } label: { Label("Weekly plan", systemImage: "calendar") }
                NavigationLink { SnowGuideView() } label: { Label("What transfers to snow", systemImage: "snowflake") }
                NavigationLink { FilmingGuideView() } label: { Label("Film yourself", systemImage: "video") }
                NavigationLink { MountGuideView() } label: { Label("Phone placement guide", systemImage: "iphone.gen3") }
            }
        }
        .navigationTitle("SBCoach")
        // By value: a closure link would swap the open page when "Up next" moves on.
        .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
    }
}
