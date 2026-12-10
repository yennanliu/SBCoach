import SBCoachKit
import SwiftUI

/// The first tab: what to practise next, this week's sessions, the last run and shortcuts to the guides.
struct HomeView: View {
    @EnvironmentObject private var store: AttemptStore
    private let catalog = LessonCatalog.bundled
    private let plan = TrainingPlan.weekly

    var body: some View {
        let attempts = store.attempts
        let progress = LessonProgress(catalog: catalog, attempts: store.outcomes)
        let sessions = min(TrainingPlan.sessionsThisWeek(attempts.map(\.date)), plan.sessionsPerWeek)
        let required = catalog.lessons.filter { !$0.isOptional }
        let passed = required.filter(progress.isPassed).count

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                upNext(progress.current, track: progress.current?.track)

                HStack(spacing: 12) {
                    NavigationLink {
                        WeeklyPlanView()
                    } label: {
                        StatCard {
                            GradientRing(progress: Double(sessions) / Double(plan.sessionsPerWeek), lineWidth: 7) {
                                Text(verbatim: "\(sessions)/\(plan.sessionsPerWeek)")
                                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                            }
                            .frame(width: 54, height: 54)
                        } caption: {
                            Text("This week: \(sessions) of \(plan.sessionsPerWeek) sessions")
                        }
                    }
                    .buttonStyle(.plain)

                    StatCard {
                        Text(verbatim: "\(passed)")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.sunset)
                            + Text(verbatim: "/\(required.count)")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(.secondary)
                    } caption: {
                        Text("Lessons passed")
                    }
                    .accessibilityElement(children: .combine)
                }

                if let last = attempts.first, let lesson = catalog.lesson(id: last.lessonId) {
                    SectionTitle("Your last run")
                    LessonLink(lesson: lesson, chevron: false) {
                        LastRunCard(attempt: last, lesson: lesson)
                    }
                    .buttonStyle(.plain)
                }

                SectionTitle("Guides")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    NavigationLink { WeeklyPlanView() } label: {
                        TileLabel(title: "Weekly plan", systemImage: "calendar", tint: Theme.sunset)
                    }
                    NavigationLink { SnowGuideView() } label: {
                        TileLabel(title: "What transfers to snow", systemImage: "snowflake", tint: Theme.color(.snowboard))
                    }
                    NavigationLink { FilmingGuideView() } label: {
                        TileLabel(title: "Film yourself", systemImage: "video.fill", tint: .purple)
                    }
                    NavigationLink { MountGuideView() } label: {
                        TileLabel(title: "Phone placement guide", systemImage: "iphone.gen3", tint: Theme.navy)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("SBCoach")
        // By value on iOS 16+: a closure link would swap the open page when "Up next" moves on.
        .lessonDestination()
    }

    @ViewBuilder private func upNext(_ lesson: Lesson?, track: Lesson.Track?) -> some View {
        if let lesson {
            LessonLink(lesson: lesson, chevron: false) {
                HeroCard {
                    HStack(spacing: 8) {
                        Image(systemName: Theme.symbol(lesson.track))
                        Text("Up next").textCase(.uppercase)
                    }
                    .font(.caption.weight(.heavy))
                    .opacity(0.9)
                    Text(verbatim: "\(lesson.id) · \(lesson.title.current)")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(lesson.summary.current)
                        .font(.subheadline)
                        .opacity(0.92)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        Text("Start lesson")
                        Image(systemName: "arrow.right")
                    }
                    .font(.headline.weight(.heavy))
                    .foregroundColor(Theme.sunset)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Capsule().fill(Color.white))
                    .padding(.top, 4)
                }
            }
            .buttonStyle(.plain)
        } else {
            HeroCard {
                Image(systemName: "trophy.fill").font(.system(size: 36, weight: .bold))
                Text("Every lesson passed. Keep linking those turns!")
                    .font(.system(.title2, design: .rounded).weight(.heavy))
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// A small white card: a big figure on top, a caption below.
private struct StatCard<Figure: View, Caption: View>: View {
    @ViewBuilder let figure: () -> Figure
    @ViewBuilder let caption: () -> Caption

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            figure().frame(height: 56, alignment: .leading)
            caption()
                .font(.footnote.weight(.semibold))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(UIColor.secondarySystemGroupedBackground)))
    }
}

private struct LastRunCard: View {
    let attempt: AttemptRecord
    let lesson: Lesson

    var body: some View {
        HStack(spacing: 14) {
            if let score = attempt.score {
                GradientRing(progress: Double(score) / 100, lineWidth: 6,
                             colors: attempt.passed ? [.green, .mint] : [Theme.sunrise, Theme.sunset]) {
                    Text(verbatim: "\(score)").font(.system(.headline, design: .rounded).weight(.heavy))
                }
                .frame(width: 52, height: 52)
            } else {
                LessonBadge(lesson: lesson, passed: true, size: 52)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Last: \(lesson.id) · \(lesson.title.current)").font(.headline)
                Group {
                    if attempt.score == nil { Text("Marked as done") } else { Text(attempt.passed ? "Passed" : "Keep practicing") }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(attempt.passed ? .green : Theme.sunset)
                Text(attempt.date, format: .dateTime.month().day().hour().minute())
                    .font(.caption).foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundColor(.secondary)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(UIColor.secondarySystemGroupedBackground)))
        .accessibilityElement(children: .combine)
    }
}

/// A bold section heading for card layouts.
struct SectionTitle: View {
    let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .rounded).weight(.heavy))
            .padding(.top, 4)
            .accessibilityAddTraits(.isHeader)
    }
}
