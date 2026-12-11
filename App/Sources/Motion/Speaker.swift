import AVFoundation
import SBCoachKit

/// Speaks short prompts in the content language, over other audio, without waiting.
final class Speaker {
    static let shared = Speaker()

    private let synthesizer = AVSpeechSynthesizer()

    /// Over the rider's music, which is turned down while SBCoach speaks.
    static let sessionOptions: AVAudioSession.CategoryOptions = [.duckOthers, .mixWithOthers]

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: Self.sessionOptions)
    }

    func say(_ text: LocalizedText, interrupt: Bool = true) {
        let language = Language.preferred()
        if interrupt { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text[language])
        utterance.voice = AVSpeechSynthesisVoice(language: language == .zhTW ? "zh-TW" : "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
        synthesizer.speak(utterance)
    }
}
