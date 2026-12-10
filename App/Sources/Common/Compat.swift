import SBCoachKit
import SwiftUI
import UIKit

// Small stand-ins for SwiftUI and Foundation APIs newer than the deployment target (iOS 15).
// Where the newer API exists, it is used; on older systems a simple equivalent takes its place.

// MARK: - Navigation

/// `NavigationStack` on iOS 16+, a stack-style `NavigationView` on iOS 15 (or with `-legacyNavigation YES`).
struct NavStack<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 16, *), !DebugOptions.legacyNavigation {
            NavigationStack(root: content)
        } else {
            NavigationView(content: content).navigationViewStyle(.stack)
        }
    }
}

/// A link to a lesson. On iOS 16+ it pushes by value (see `lessonDestination()`). On iOS 15 it asks the
/// screen's `lessonDestination()` to open the lesson. Either way the open page doesn't depend on the row:
/// when the list changes under it (Home's "Up next" moves on after "Mark as done"), the page stays open.
/// A plain closure `NavigationLink` would pop it on iOS 15.
struct LessonLink<Label: View>: View {
    let lesson: Lesson
    /// iOS 15 rows show a chevron like a navigation link; cards that draw their own pass false.
    var chevron = true
    @ViewBuilder let label: () -> Label
    @Environment(\.openLesson) private var openLesson

    var body: some View {
        if #available(iOS 16, *), !DebugOptions.legacyNavigation {
            NavigationLink(value: lesson, label: label)
        } else if let openLesson {
            Button { openLesson(lesson) } label: {
                HStack {
                    label()
                    if chevron {
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(Color(UIColor.tertiaryLabel))
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(destination: { LessonDetailView(lesson: lesson) }, label: label)
        }
    }
}

private struct OpenLessonKey: EnvironmentKey {
    static let defaultValue: ((Lesson) -> Void)? = nil
}

extension EnvironmentValues {
    /// Set by `lessonDestination()` on iOS 15: opens a lesson from screen-level state.
    var openLesson: ((Lesson) -> Void)? {
        get { self[OpenLessonKey.self] }
        set { self[OpenLessonKey.self] = newValue }
    }
}

/// iOS 15: one hidden link per screen, driven by state that the list's rows only set.
private struct LegacyLessonDestination: ViewModifier {
    @State private var lesson: Lesson?

    func body(content: Content) -> some View {
        content
            .environment(\.openLesson) { lesson = $0 }
            .background(
                NavigationLink(isActive: Binding(get: { lesson != nil }, set: { if !$0 { lesson = nil } })) {
                    if let lesson { LessonDetailView(lesson: lesson) }
                } label: {
                    EmptyView()
                }
                .hidden()
            )
    }
}

extension View {
    /// Where `LessonLink`s go. Put it on the list that contains them.
    @ViewBuilder func lessonDestination() -> some View {
        if #available(iOS 16, *), !DebugOptions.legacyNavigation {
            navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
        } else {
            modifier(LegacyLessonDestination())
        }
    }

    /// A gentle pulse on SF Symbols where the system supports it (iOS 17+); nothing on older systems.
    /// `repeating` passes `.repeating`, as `symbolEffect(.pulse, options: .repeating, …)` would.
    @ViewBuilder func pulsing(_ active: Bool, repeating: Bool = false) -> some View {
        if #available(iOS 17, *) {
            symbolEffect(.pulse, options: repeating ? .repeating : .default, isActive: active)
        } else {
            self
        }
    }
}

// MARK: - Rows and states

/// A title with a value on the right, like `LabeledContent` (iOS 16+).
struct ValueRow<Title: View, Value: View>: View {
    @ViewBuilder let title: () -> Title
    @ViewBuilder let value: () -> Value

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) { title() }
            Spacer(minLength: 12)
            value().foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

extension ValueRow where Title == Text, Value == Text {
    init(_ title: LocalizedStringKey, value: String) {
        self.init(title: { Text(title) }, value: { Text(value) })
    }

    init(verbatim title: String, value: String) {
        self.init(title: { Text(verbatim: title) }, value: { Text(value) })
    }
}

/// A centered icon, title and hint for an empty screen, like `ContentUnavailableView` (iOS 17+).
struct EmptyStateView: View {
    let title: LocalizedStringKey
    let systemImage: String
    let message: LocalizedStringKey

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage).font(.system(size: 48)).foregroundStyle(.secondary)
            Text(title).font(.title2.bold())
            Text(message).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Sharing

/// Shares a file with the system share sheet, like `ShareLink` (iOS 16+).
struct ShareButton<Label: View>: View {
    let url: URL
    @ViewBuilder let label: () -> Label
    @State private var isPresented = false

    var body: some View {
        Button { isPresented = true } label: { label() }
            .sheet(isPresented: $isPresented) { ActivitySheet(items: [url]) }
    }
}

private struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// MARK: - Time and files

extension Task where Success == Never, Failure == Never {
    /// `Task.sleep(for: .seconds(…))` without `Duration` (iOS 16+).
    static func sleep(seconds: Double) async throws {
        try await sleep(nanoseconds: UInt64(max(seconds, 0) * 1_000_000_000))
    }
}

enum TimeText {
    /// "m:ss", for elapsed seconds.
    static func minuteSecond(_ seconds: Double) -> String {
        let total = max(Int(seconds), 0)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

enum AppDirectory {
    static var documents: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var applicationSupport: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0] }
}
