import SwiftUI

/// The safety and disclaimer text, shown in onboarding and in About.
struct SafetyNotice: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Ride safely", systemImage: "shield.lefthalf.filled").font(.headline)
            Text("Skateboarding can cause injuries. Always wear a helmet, wrist guards and knee pads. Practice on a flat, empty area away from cars and people, at low speed. Never look at your phone while riding.")
            Text("SBCoach gives training feedback, not professional instruction. You ride at your own risk.")
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }
}
