import SwiftUI

/// Where to put the phone, and how, for each mount mode.
struct MountGuideView: View {
    var body: some View {
        List {
            Section {
                GuideStep(symbol: "iphone.gen3", text: "Put the phone in a slim, hard, shock-absorbing case.")
                GuideStep(symbol: "rectangle.and.arrow.up.right.and.arrow.down.left", text: "Strap it under the deck, centered between the trucks, screen facing the deck or the ground. Any direction works: calibration figures it out.")
                GuideStep(symbol: "ruler", text: "Check ground clearance: with you standing on the board, the phone must not touch the ground, even when you tilt it fully onto each edge.")
                GuideStep(symbol: "hand.raised", text: "Shake the board: the phone must not move. A loose phone gives wrong angles.")
            } header: {
                Text("Under the board (most accurate)")
            } footer: {
                Text("Best for the snowboard drills (B3–B6), which measure the board's edge angle directly.")
            }

            Section {
                GuideStep(symbol: "figure.stand", text: "Put the phone in a front trouser pocket or a tight armband, so it doesn't bounce.")
                GuideStep(symbol: "arrow.triangle.2.circlepath", text: "Calibrate again every time you put it back in the pocket.")
                GuideStep(symbol: "lock.iphone", text: "You can lock the screen: SBCoach keeps recording. Keep the app open, though: don't switch to another app.")
                GuideStep(symbol: "exclamationmark.circle", text: "Keep your knees bent about the same while riding: in a pocket, bending them more reads like leaning onto your toes.")
            } header: {
                Text("In your pocket (safest)")
            } footer: {
                Text("Measures your body lean, not the board, so angles are smaller and results are approximate. Good for the basics (A2–A5) and edge rocking (B2).")
            }

            Section("Surfskate or regular board") {
                GuideStep(symbol: "slider.horizontal.3", text: "Pick your board type in Settings: each has its own thresholds. On a regular skateboard, slightly looser trucks make leaning and turning easier.")
            }
        }
        .navigationTitle("Phone placement")
    }
}

private struct GuideStep: View {
    let symbol: String
    let text: LocalizedStringKey

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint)
        }
    }
}
