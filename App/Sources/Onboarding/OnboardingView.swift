import SwiftUI

struct OnboardingView: View {
    let onDone: () -> Void

    @State private var acceptedSafety = false

    var body: some View {
        NavStack {
            Form {
                Section {
                    HeroCard {
                        Image(systemName: "figure.skateboarding")
                            .font(.system(size: 40, weight: .bold))
                            .accessibilityHidden(true)
                        Text("Learn to ride a skateboard, then train your snowboard turns on it. Your iPhone measures your edges and turns.")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .cardRow()
                }
                ProfileForm()
                Section {
                    SafetyNotice()
                    Toggle("I understand and will ride safely", isOn: $acceptedSafety)
                }
                Section {
                    Button("Start", action: onDone)
                        .buttonStyle(.primary)
                        .disabled(!acceptedSafety)
                        .cardRow()
                }
            }
            .navigationTitle("Welcome to SBCoach")
        }
    }
}
