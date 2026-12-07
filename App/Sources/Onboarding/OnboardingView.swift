import SwiftUI

struct OnboardingView: View {
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "figure.skateboarding")
                            .font(.system(size: 44))
                            .foregroundStyle(.tint)
                        Text("Learn to ride a skateboard, then train your snowboard turns on it. Your iPhone measures your edges and turns.")
                    }
                    .padding(.vertical, 8)
                }
                ProfileForm()
                Section {
                    Button("Start", action: onDone)
                        .frame(maxWidth: .infinity)
                        .bold()
                }
            }
            .navigationTitle("Welcome to SBCoach")
        }
    }
}
