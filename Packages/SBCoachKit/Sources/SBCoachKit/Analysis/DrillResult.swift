import Foundation

/// The outcome of one drill run: a score, pass/fail, the numbers behind it, and the one thing to fix.
public struct DrillResult: Equatable, Sendable {
    /// 0–100.
    public let score: Int
    public let passed: Bool
    public let metrics: [Metric]
    /// The single most useful thing to work on next.
    public let tip: Tip

    public init(score: Double, passed: Bool, metrics: [Metric], tip: Tip) {
        self.score = Int((min(max(score, 0), 1) * 100).rounded())
        self.passed = passed
        self.metrics = metrics
        self.tip = passed ? .greatJob : tip
    }
}

/// A measured value shown on the results screen.
public struct Metric: Equatable, Sendable {
    public let name: LocalizedText
    public let value: Double
    public let unit: String
    /// The value needed to pass, if there is one.
    public let target: Double?

    public init(_ name: LocalizedText, _ value: Double, unit: String, target: Double? = nil) {
        self.name = name
        self.value = value
        self.unit = unit
        self.target = target
    }

    /// Value with unit, e.g. "12.3°" or "4".
    public var formatted: String {
        let digits = unit == "×" || unit.isEmpty ? 0 : 1
        return value.formatted(.number.precision(.fractionLength(digits))) + unit
    }
}

/// Coaching tips. Each run shows exactly one.
public enum Tip: String, CaseIterable, Sendable {
    case greatJob, keepLevel, moreToe, moreHeel, holdEdgeLonger, deeperEdge,
         smootherEdgeChange, quickerEdgeChange, linkTurns, steadyRhythm, turnShoulders, rideLonger, tighterTurns, fullLoops, widerSwings, evenWithinSets, feetOnBoard, weightOffToes, weightOffHeels

    public var text: LocalizedText {
        switch self {
        case .greatJob:
            LocalizedText(en: "Great job! Keep it up.", zhTW: "做得很好！繼續保持。")
        case .keepLevel:
            LocalizedText(en: "Bend your knees a little and keep your weight centered over the board.",
                          zhTW: "膝蓋微彎，重心放在板子正中間。")
        case .moreToe:
            LocalizedText(en: "Your toe-side edge is weaker. Press more with your toes and bend your knees forward.",
                          zhTW: "你的前刃比較弱。腳尖多壓一點，膝蓋往前彎。")
        case .moreHeel:
            LocalizedText(en: "Your heel-side edge is weaker. Press your heels and sit back a little, like on a chair.",
                          zhTW: "你的後刃比較弱。壓腳跟，臀部微微往後坐，像坐椅子一樣。")
        case .holdEdgeLonger:
            LocalizedText(en: "Keep the pressure on the edge longer, all the way through the turn.",
                          zhTW: "在刃上維持壓力久一點，一直到轉彎結束。")
        case .deeperEdge:
            LocalizedText(en: "Tilt the board more: bend your knees and ankles deeper into the turn.",
                          zhTW: "板子再傾斜多一點：轉彎時膝蓋和腳踝彎得更深。")
        case .smootherEdgeChange:
            LocalizedText(en: "Slow the edge change down: roll through flat in about half a second, no snapping.",
                          zhTW: "換刃放慢一點：用大約半秒經過平板，不要猛換。")
        case .quickerEdgeChange:
            LocalizedText(en: "Don't stay flat so long: go straight from one edge to the next.",
                          zhTW: "不要在平板停太久：直接從一個刃換到下一個刃。")
        case .linkTurns:
            LocalizedText(en: "Change edges right after each turn to link them, and turn a bit more each time.",
                          zhTW: "每個轉彎結束後馬上換刃把轉彎串起來，每次也轉多一點。")
        case .steadyRhythm:
            LocalizedText(en: "Keep a steady rhythm: make every turn about the same length (\"up – down – up – down\").",
                          zhTW: "保持穩定節奏：每個轉彎長度差不多（「起—壓—起—壓」）。")
        case .turnShoulders:
            LocalizedText(en: "Turn your shoulders first and the board will follow.",
                          zhTW: "先轉肩膀，板子就會跟著轉。")
        case .rideLonger:
            LocalizedText(en: "Keep going a bit longer so there's enough to measure.",
                          zhTW: "多滑一下，才有足夠的資料可以分析。")
        case .tighterTurns:
            LocalizedText(en: "Make each set of turns shorter than the last: start wide and slow, finish tight and quick.",
                          zhTW: "每一組轉彎都要比前一組短：先大而慢，最後小而快。")
        case .fullLoops:
            LocalizedText(en: "Keep turning until you've gone all the way around, then change edges and loop back the other way.",
                          zhTW: "持續轉到繞完整一圈，再換刃往另一邊繞回來。")
        case .widerSwings:
            LocalizedText(en: "Swing the nose further each time: turn your shoulders and hips, and keep the back foot over the tail.",
                          zhTW: "每次板頭擺動再大一點：轉動肩膀和髖部，後腳保持在板尾上方。")
        case .evenWithinSets:
            LocalizedText(en: "Keep the turns inside each set about the same length: all the wide ones wide, all the tight ones tight.",
                          zhTW: "每一組裡的轉彎長度要差不多：大彎都一樣大，小彎都一樣小。")
        case .feetOnBoard:
            LocalizedText(en: "Keep both feet on the board between turns. If you need to push, stop and start a new run.",
                          zhTW: "轉彎之間兩腳都要留在板子上。需要推地的話，停下來重新開始一趟。")
        case .weightOffToes:
            LocalizedText(en: "Your weight sits on your toes. Move it back to the middle, between heels and toes, until the board is level.",
                          zhTW: "你的重心偏在腳尖。往回移到腳跟和腳尖中間，直到板子水平。")
        case .weightOffHeels:
            LocalizedText(en: "Your weight sits on your heels. Move your hips forward over your feet until the board is level.",
                          zhTW: "你的重心偏在腳跟。髖部往前移到雙腳上方，直到板子水平。")
        }
    }
}
