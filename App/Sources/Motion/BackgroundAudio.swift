import AVFoundation

/// Keeps SBCoach running while the screen is locked, so a phone in a pocket keeps recording.
///
/// iOS suspends an app soon after its screen locks, and a suspended app gets no CoreMotion updates:
/// a rider who locked the phone before pocketing it recorded nothing. With the `audio` background mode
/// (Info.plist), an app that is playing audio keeps running. During calibration and rides SBCoach
/// speaks prompts and plays edge ticks; between them this plays silence so the audio, and the
/// recording, don't stop. It mixes with the rider's music and only runs while a recording needs it.
final class BackgroundAudio {
    static let shared = BackgroundAudio()

    private var engine: AVAudioEngine?
    /// How many recordings need it (calibration, a ride, sensor check).
    private var users = 0

    private init() {
        // A phone call or an alarm stops the engine; start it again afterwards if a recording still needs it.
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                               queue: .main) { [weak self] note in
            guard let self, users > 0,
                  let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            if let engine {
                try? AVAudioSession.sharedInstance().setActive(true)
                try? engine.start()
            } else {
                start()
            }
        }
    }

    func begin() {
        users += 1
        // Also retries when an earlier start failed (e.g. during a call), not only for the first user.
        guard engine == nil else { return }
        #if !targetEnvironment(simulator)
        start()
        #endif
    }

    func end() {
        guard users > 0 else { return }
        users -= 1
        guard users == 0 else { return }
        engine?.stop()
        engine = nil
    }

    private func start() {
        let session = AVAudioSession.sharedInstance()
        // Same mix-only category as Speaker (it must not duck the rider's music for the whole ride).
        _ = Speaker.shared
        try? session.setCategory(.playback, options: Speaker.sessionOptions)
        try? session.setActive(true)

        let engine = AVAudioEngine()
        let format = engine.outputNode.inputFormat(forBus: 0)
        let silence = AVAudioSourceNode { isSilence, _, _, buffers -> OSStatus in
            isSilence.pointee = true
            for buffer in UnsafeMutableAudioBufferListPointer(buffers) {
                if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
            }
            return noErr
        }
        engine.attach(silence)
        engine.connect(silence, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            self.engine = engine
        } catch {
            self.engine = nil
        }
    }
}
