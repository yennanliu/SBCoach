import SwiftUI

struct OnboardingView: View {
    let onDone: () -> Void

    @State private var acceptedSafety = false

    var body: some View {
        NavStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "figure.skateboarding")
                            .font(.system(size: 44))
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                        Text("Learn to ride a skateboard, then train your snowboard turns on it. Your iPhone measures your edges and turns.")
                    }
                    .padding(.vertical, 8)
                }
                ProfileForm()
                Section {
                    SafetyNotice()
                    Toggle("I understand and will ride safely", isOn: $acceptedSafety)
                }
                Section {
                    Button("Start", action: onDone)
                        .frame(maxWidth: .infinity)
                        .font(.body.bold())
                        .disabled(!acceptedSafety)
                }
            }
            .navigationTitle("Welcome to SBCoach")
        }
    }
}
