import Foundation

extension DrillSpec {
    /// What the rider must do to pass, in plain words.
    public var goal: LocalizedText {
        let n = reps ?? 1
        let s = seconds.map { $0.formatted(.number.precision(.fractionLength(0...1))) } ?? "1"
        let tol = toleranceDeg.map { $0.formatted(.number.precision(.fractionLength(0))) } ?? "3"
        switch kind {
        case .steady:
            return LocalizedText(en: "Keep the board level (within ±\(tol)°) for \(s) s.",
                                 zhTW: "板子保持水平（±\(tol)° 內）\(s) 秒。")
        case .stance:
            return LocalizedText(en: "Stand in the basic stance for \(s) s: board level (weight centred heel to toe) and steady.",
                                 zhTW: "以基本站姿站 \(s) 秒：板子水平（重心在前後刃中間）且穩定。")
        case .edgeHold where bothEdges == true:
            return LocalizedText(en: "Hold the toe edge, then the heel edge, for at least \(s) s each.",
                                 zhTW: "前刃、後刃各維持至少 \(s) 秒。")
        case .edgeHold:
            return LocalizedText(en: "Hold one edge for \(s) s.",
                                 zhTW: "維持同一個刃 \(s) 秒。")
        case .rocking:
            return LocalizedText(en: "Rock heel ↔ toe \(n) times.",
                                 zhTW: "前後刃來回搖擺 \(n) 次。")
        case .edgeChange:
            return LocalizedText(en: "Make \(n) smooth edge changes.",
                                 zhTW: "完成 \(n) 次平順的換刃。")
        case .cTurn:
            return LocalizedText(en: "Make \(n == 1 ? "a complete turn" : "\(n) complete turns") (90°+) on one edge.",
                                 zhTW: "在同一刃上完成 \(n) 個完整轉彎（90° 以上）。")
        case .sTurn where noFootDown == true:
            return LocalizedText(en: "Link \(n) turns in a row with a steady rhythm, without pushing or putting a foot down.",
                                 zhTW: "以穩定節奏連續完成 \(n) 個轉彎，中間不推地、不踩地。")
        case .sTurn:
            return LocalizedText(en: "Link \(n) turns with a steady rhythm.",
                                 zhTW: "以穩定節奏連續完成 \(n) 個轉彎。")
        case .pivot:
            return LocalizedText(en: "Pivot 45° or more in under 1 second.",
                                 zhTW: "1 秒內轉向 45° 以上。")
        case .radiusLadder:
            let n = reps ?? 9  // the evaluator's default
            return LocalizedText(en: "Link \(n) turns: a third wide and slow, a third medium, a third tight and quick.",
                                 zhTW: "連續 \(n) 個轉彎：前三分之一大而慢、中間三分之一中等、最後三分之一小而快。")
        case .figure8:
            return LocalizedText(en: "Ride a figure 8: a full loop one way, then a full loop the other way.",
                                 zhTW: "滑一個 8 字：先往一邊繞完整一圈，再往另一邊繞一圈。")
        case .ticTac:
            let n = reps ?? 10  // the evaluator's default
            return LocalizedText(en: "Swing the nose left and right \(n) times, at an even beat.",
                                 zhTW: "板頭左右擺動 \(n) 次，節奏平均。")
        }
    }
}
