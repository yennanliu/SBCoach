import SBCoachKit
import SwiftUI

struct LessonListView: View {
    @EnvironmentObject private var store: AttemptStore
    private let catalog = LessonCatalog.bundled

    var body: some View {
        let progress = LessonProgress(catalog: catalog, attempts: store.outcomes)
        List {
            Section {
                NavigationLink {
                    WeeklyPlanView()
                } label: {
                    Label("Weekly plan", systemImage: "calendar")
                }
            }
            ForEach(Lesson.Track.allCases, id: \.self) { track in
                Section {
                    TrackHeader(track: track, progress: progress, catalog: catalog)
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
                        LessonLink(lesson: lesson) {
                            LessonRow(lesson: lesson, passed: progress.isPassed(lesson), isNext: progress.current == lesson)
                        }
                    }
                } header: {
                    Text(track.title)
                }
            }
        }
        .navigationTitle("Lessons")
        .lessonDestination()
    }
}

private struct LessonRow: View {
    let lesson: Lesson
    let passed: Bool
    /// The first lesson not passed yet: the suggested one. Every lesson is open.
    let isNext: Bool

    var body: some View {
        HStack(spacing: 14) {
            LessonBadge(lesson: lesson, passed: passed, highlighted: isNext)
            VStack(alignment: .leading, spacing: 3) {
                Text(lesson.title.current).font(.headline)
                Text(lesson.summary.current).font(.subheadline).foregroundColor(.secondary)
                if lesson.isOptional {
                    Text("Extra practice").font(.caption.weight(.semibold)).foregroundColor(Theme.color(lesson.track))
                }
            }
            Spacer(minLength: 4)
            if passed {
                Image(systemName: "checkmark.seal.fill").foregroundColor(.green).font(.title3)
                    .accessibilityLabel("Passed")
            } else if isNext {
                Pill(text: "Next")
            }
        }
        .padding(.vertical, 4)
    }
}

/// Track progress at the top of each section: icon, "3 of 8 passed" and a gradient bar.
private struct TrackHeader: View {
    let track: Lesson.Track
    let progress: LessonProgress
    let catalog: LessonCatalog

    var body: some View {
        let lessons = catalog.lessons(in: track).filter { !$0.isOptional }
        let passed = lessons.filter(progress.isPassed).count
        HStack(spacing: 14) {
            Image(systemName: Theme.symbol(track))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Theme.color(track)))
            VStack(alignment: .leading, spacing: 6) {
                Text("\(passed) of \(lessons.count) passed").font(.subheadline.weight(.bold))
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.secondary.opacity(0.15))
                        Capsule().fill(Theme.gradient)
                            .frame(width: geometry.size.width * CGFloat(lessons.isEmpty ? 0 : Double(passed) / Double(lessons.count)))
                    }
                }
                .frame(height: 8)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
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
