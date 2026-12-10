import SBCoachKit
import SwiftUI

struct LessonDetailView: View {
    let lesson: Lesson

    @EnvironmentObject private var store: AttemptStore
    @AppStorage(SettingsKey.board) private var board: BoardType = .surfskate
    @AppStorage(SettingsKey.mount) private var mount: MountMode = .pocket

    private var progress: LessonProgress {
        LessonProgress(catalog: .bundled, attempts: store.outcomes)
    }

    var body: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 14) {
                    LessonBadge(lesson: lesson, passed: progress.isPassed(lesson), highlighted: true, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: Theme.symbol(lesson.track))
                            Text(lesson.track.title)
                        }
                        .font(.caption.weight(.heavy))
                        .foregroundColor(Theme.color(lesson.track))
                        Text(lesson.summary.current)
                            .font(.body.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 6)
            }

            if let drill = lesson.drill {
                Section("How it looks") {
                    DrillDemoView(kind: drill.kind)
                        .padding(.vertical, 4)
                }
            }

            Section("Videos") {
                LessonVideos(lesson: lesson)
            }

            Section("Steps") {
                ForEach(Array(lesson.steps.current.enumerated()), id: \.offset) { index, step in
                    VStack(alignment: .leading, spacing: 8) {
                        Label {
                            Text(step)
                        } icon: {
                            Text("\(index + 1)").font(.callout.monospacedDigit().bold()).foregroundStyle(.tint)
                        }
                        if index < lesson.stepDemos.count {
                            StepDemoView(step: lesson.stepDemos[index])
                        }
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("step-\(index + 1)")
                }
            }

            Section("Common mistakes") {
                ForEach(lesson.commonMistakes.current, id: \.self) { mistake in
                    Label(mistake, systemImage: "exclamationmark.triangle")
                }
            }

            if !lesson.tips.current.isEmpty {
                Section("Tips") {
                    ForEach(lesson.tips.current, id: \.self) { tip in
                        Label(tip, systemImage: "lightbulb")
                    }
                }
            }

            Section {
                practice
            }

            if lesson.track == .snowboard {
                if lesson.drill?.kind == .sTurn, progress.isPassed(lesson) {
                    FirstDayOnSnowSection()
                }
                Section {
                    NavigationLink("From skateboard to snow") { SnowGuideView() }
                    NavigationLink("Film yourself") { FilmingGuideView() }
                }
            }
        }
        .navigationTitle(lesson.title.current)
        .safeAreaInset(edge: .bottom) { callToAction }
    }

    /// Always in reach at the bottom: start the drill, or mark a lesson without one as done.
    @ViewBuilder private var callToAction: some View {
        if let drill = lesson.drill {
            NavigationLink {
                PracticeView(lesson: lesson, drill: drill)
            } label: {
                Label("Practice", systemImage: "figure.skateboarding")
            }
            .buttonStyle(.primary)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.ultraThinMaterial)
        } else if !progress.isPassed(lesson) {
            Button {
                store.add(AttemptRecord(lessonId: lesson.id, passed: true, board: board, mount: mount))
                Haptics.success()
            } label: {
                Label("Mark as done", systemImage: "checkmark.circle")
            }
            .buttonStyle(.primary)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.ultraThinMaterial)
        } else {
            // Confirms "Mark as done" where the rider tapped it.
            Label("Done", systemImage: "checkmark.seal.fill")
                .font(.headline.weight(.heavy))
                .foregroundColor(.green)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Capsule().fill(Color.green.opacity(0.14)))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.ultraThinMaterial)
                .transition(.scale.combined(with: .opacity))
        }
    }

    @ViewBuilder private var practice: some View {
        if let drill = lesson.drill {
            Label(drill.goal.current, systemImage: "target")
            if !lesson.recommendedMounts.contains(mount) {
                Label("This drill measures the board itself. Put the phone under the board for accurate results.", systemImage: "iphone.gen3")
                    .font(.footnote).foregroundStyle(.orange)
            }
            if progress.isPassed(lesson) {
                Label("Passed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Text("Passes in your last 3 tries: \(progress.recentPasses(lesson)) of \(LessonProgress.required) needed")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } else if progress.isPassed(lesson) {
            Label("Done", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        } else {
            Label("No drill to measure: read the steps, try them, then mark the lesson as done.", systemImage: "hand.thumbsup")
                .foregroundColor(.secondary)
        }
    }
}

/// Curated videos when online; otherwise (or when none are curated yet) a YouTube search link.
private struct LessonVideos: View {
    let lesson: Lesson
    @ObservedObject private var connectivity = Connectivity.shared

    var body: some View {
        if !connectivity.isOnline {
            Label("Videos are available when you're online. The steps below work offline.", systemImage: "wifi.slash")
                .foregroundStyle(.secondary)
        } else {
            ForEach(lesson.videos, id: \.youtubeId) { video in
                VStack(alignment: .leading, spacing: 4) {
                    YouTubePlayerView(video: video)
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text(video.channel).font(.caption).foregroundStyle(.secondary)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
            }
            Link(destination: lesson.searchURL()) {
                Label(lesson.videos.isEmpty ? "Find videos on YouTube" : "More on YouTube", systemImage: "play.rectangle")
            }
        }
    }
}
