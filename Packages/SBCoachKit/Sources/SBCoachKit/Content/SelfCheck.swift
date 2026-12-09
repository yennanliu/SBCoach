import Foundation

/// Yes/no questions the rider answers after a snowboard drill (from the S-turn guides, issue #8).
/// Some of them the phone can also judge; the results screen shows both answers side by side.
public enum SelfCheckItem: String, CaseIterable, Codable, Sendable {
    case kneesSoft, turnByWeight, evenArcs, linkedTurns, noFootDown, variedRadius, quietShoulders, eyesAhead

    public var text: LocalizedText {
        switch self {
        case .kneesSoft:
            LocalizedText(en: "My knees stayed bent and soft.", zhTW: "膝蓋一直保持微彎、有彈性。")
        case .turnByWeight:
            LocalizedText(en: "I turned by shifting my weight, not by kicking the board.", zhTW: "我靠重心轉彎，不是踢板。")
        case .evenArcs:
            LocalizedText(en: "My left and right arcs were about the same size.", zhTW: "左右弧線大小差不多。")
        case .linkedTurns:
            LocalizedText(en: "I linked my turns without stopping between them.", zhTW: "我連續轉彎，中間沒有停下來。")
        case .noFootDown:
            LocalizedText(en: "I didn't put a foot down to keep my balance.", zhTW: "我沒有踩地維持平衡。")
        case .variedRadius:
            LocalizedText(en: "I could make both wide and tight turns.", zhTW: "我能做大彎，也能做小彎。")
        case .quietShoulders:
            LocalizedText(en: "I didn't twist my shoulders too much.", zhTW: "我沒有過度扭轉肩膀。")
        case .eyesAhead:
            LocalizedText(en: "I looked where I was going, not at the board.", zhTW: "我看前進方向，不是看板子。")
        }
    }

    /// The phone's answer to the same question, from the drill's metrics; `nil` when it can't tell.
    public func phoneVerdict(_ result: DrillResult) -> Bool? {
        func value(_ name: LocalizedText) -> Double? { result.metrics.first { $0.name == name }?.value }
        typealias Name = DrillEvaluator.Name
        switch self {
        case .evenArcs:
            guard let toe = value(Name.toePeak), let heel = value(Name.heelPeak), toe > 0, heel > 0 else { return nil }
            return (0.7...1.3).contains(heel / toe)
        case .linkedTurns:
            // Same bar as the drill, so a passed run never shows "not yet" here.
            guard let metric = result.metrics.first(where: { $0.name == Name.linkedTurns }) else { return nil }
            return metric.value >= (metric.target ?? 4)
        case .variedRadius:
            guard let wide = value(Name.wideTurn), let tight = value(Name.tightTurn), wide > 0, tight > 0 else { return nil }
            return tight <= wide * DrillEvaluator.ladderStep * DrillEvaluator.ladderStep
        case .noFootDown:
            // Only B11 measures pushes, and only with the phone on the board.
            guard let pushes = value(Name.footDowns) else { return nil }
            return pushes == 0
        case .kneesSoft, .turnByWeight, .quietShoulders, .eyesAhead:
            return nil
        }
    }
}
