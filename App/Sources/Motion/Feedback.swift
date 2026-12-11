import AudioToolbox
import SBCoachKit
import UIKit

/// Short sounds and spoken lines while riding. The rider never needs to look at the screen.
enum Feedback {
    /// A soft tick each time the rider gets onto an edge.
    static func tick() {
        AudioServicesPlaySystemSound(1057)
    }

    /// Keeps the screen on during practice. If the rider locks it anyway, `BackgroundAudio` keeps recording.
    static func keepScreenAwake(_ awake: Bool) {
        UIApplication.shared.isIdleTimerDisabled = awake
    }
}

extension Prompt {
    static let countdown = LocalizedText(en: "Get ready. Three, two, one, go!", zhTW: "準備。三、二、一，開始！")
    static let passed = LocalizedText(en: "Passed! Well done.", zhTW: "過關！做得好。")
    static let interrupted = LocalizedText(en: "The recording stopped. Keep SBCoach open and try again.",
                                           zhTW: "錄製中斷了。請保持 SBCoach 開啟，再試一次。")
}
