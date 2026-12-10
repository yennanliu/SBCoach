import SBCoachKit
import SwiftUI
import UIKit

/// SBCoach's look: the sunset gradient of the app icon, bold type, rounded cards. Works on iOS 15+.
enum Theme {
    /// Icon colours: orange → sunset red, and the deep navy of the board.
    static let sunrise = Color(red: 1.00, green: 0.62, blue: 0.20)
    static let sunset = Color(red: 0.93, green: 0.30, blue: 0.20)
    static let navy = Color(red: 0.12, green: 0.14, blue: 0.22)

    static let gradient = LinearGradient(colors: [sunrise, sunset], startPoint: .topLeading, endPoint: .bottomTrailing)
    /// Hero cards: the gradient with a deeper corner, so white text stays readable.
    static let heroGradient = LinearGradient(colors: [sunrise, sunset, Color(red: 0.62, green: 0.16, blue: 0.24)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cornerRadius: CGFloat = 20

    /// Skateboard basics in warm orange, snowboard drills in icy blue.
    static func color(_ track: Lesson.Track) -> Color {
        switch track {
        case .skateboard: sunrise
        case .snowboard: Color(red: 0.18, green: 0.52, blue: 0.96)
        }
    }

    static func symbol(_ track: Lesson.Track) -> String {
        switch track {
        case .skateboard: "figure.skateboarding"
        case .snowboard: "snowflake"
        }
    }
}

// MARK: - Cards

/// A bold card on the brand gradient, white text, with a soft glow underneath.
struct HeroCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .foregroundColor(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack(alignment: .topTrailing) {
                    Theme.heroGradient
                    // A big faint skateboarder in the corner, like a watermark.
                    Image(systemName: "figure.skateboarding")
                        .font(.system(size: 120, weight: .bold))
                        .foregroundColor(.white.opacity(0.12))
                        .rotationEffect(.degrees(-8))
                        .offset(x: 24, y: -10)
                        .accessibilityHidden(true)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .shadow(color: Theme.sunset.opacity(0.35), radius: 14, x: 0, y: 8)
    }
}

extension View {
    /// Removes the list's row chrome so a card can stand on its own in a `List`.
    func cardRow() -> some View {
        listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

// MARK: - Rings and badges

/// A progress ring on the brand gradient, with any content in the middle.
struct GradientRing<Center: View>: View {
    let progress: Double
    var lineWidth: CGFloat = 10
    var colors: [Color] = [Theme.sunrise, Theme.sunset]
    @ViewBuilder let center: () -> Center
    @State private var shown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(shown, 0), 1)))
                .stroke(AngularGradient(colors: colors + [colors[0]], center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            center()
        }
        .onAppear {
            if reduceMotion { shown = progress } else { withAnimation(.spring(response: 0.9, dampingFraction: 0.8)) { shown = progress } }
        }
        .onChange(of: progress) { value in withAnimation(.easeOut(duration: 0.4)) { shown = value } }
    }
}

/// The lesson id in a rounded square: brand gradient for the suggested lesson, green when passed.
struct LessonBadge: View {
    let lesson: Lesson
    var passed = false
    var highlighted = false
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(fill)
            if passed {
                Image(systemName: "checkmark").font(.system(size: size * 0.42, weight: .heavy))
            } else {
                Text(verbatim: lesson.id).font(.system(size: size * 0.34, weight: .heavy, design: .rounded))
            }
        }
        .foregroundColor(passed || highlighted ? .white : Theme.color(lesson.track))
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var fill: AnyShapeStyle {
        if passed { return AnyShapeStyle(Color.green) }
        if highlighted { return AnyShapeStyle(Theme.gradient) }
        return AnyShapeStyle(Theme.color(lesson.track).opacity(0.14))
    }
}

/// A small capsule label, e.g. "Next".
struct Pill: View {
    let text: LocalizedStringKey
    var filled = true

    var body: some View {
        Text(text)
            .font(.caption.weight(.heavy))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .foregroundColor(filled ? .white : Theme.sunset)
            .background(Capsule().fill(filled ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.sunset.opacity(0.14))))
    }
}

/// A rounded tile with an icon in a coloured circle and a title, for grids of shortcuts.
struct TileLabel: View {
    let title: LocalizedStringKey
    let systemImage: String
    var tint: Color = Theme.sunset

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(tint))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(UIColor.secondarySystemGroupedBackground)))
    }
}

// MARK: - Buttons

/// The main call to action: a full-width gradient capsule with a light tap haptic.
struct PrimaryButtonStyle: ButtonStyle {
    var onDark = false

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButton(configuration: configuration, onDark: onDark)
    }
}

private struct PrimaryButton: View {
    let configuration: ButtonStyleConfiguration
    let onDark: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.headline.weight(.heavy))
            .foregroundColor(onDark ? Theme.sunset : .white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Capsule().fill(onDark ? AnyShapeStyle(Color.white) : AnyShapeStyle(Theme.gradient)))
            .shadow(color: (onDark ? Color.black : Theme.sunset).opacity(configuration.isPressed ? 0.1 : 0.3),
                    radius: configuration.isPressed ? 4 : 10, x: 0, y: configuration.isPressed ? 2 : 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in if pressed { Haptics.tap() } }
            .saturation(isEnabled ? 1 : 0)
            .opacity(isEnabled ? 1 : 0.45)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
    static var primaryOnDark: PrimaryButtonStyle { PrimaryButtonStyle(onDark: true) }
}

// MARK: - Haptics

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
