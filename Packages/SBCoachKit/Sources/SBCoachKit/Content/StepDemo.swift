import Foundation

/// The small animation next to one lesson step. Most show the rider on the board;
/// steps that aren't a board movement (gear, where to practice) show an icon instead.
public enum StepDemo: String, Codable, CaseIterable, Sendable {
    // Icons.
    case gear, flatGround, scanGround, fall, noPhone, findStance, marks
    // The foot-placement diagram.
    case feet
    // The rider on the board.
    case stance, push, glide, brake, heelPress, toePress, rock, heelTurn, toeTurn, edgeChange, sTurn,
         lookAhead, flexExtend, quietUpperBody, pivot, ticTac, ladder, figure8

    /// SF Symbol for the icon steps; `nil` for steps drawn as an animation.
    public var symbol: String? {
        switch self {
        case .gear: "shield.lefthalf.filled"
        case .flatGround: "road.lanes"
        case .scanGround: "eye"
        case .fall: "figure.fall"
        case .noPhone: "iphone.slash"
        case .findStance: "figure.walk"
        case .marks: "mappin.and.ellipse"
        default: nil
        }
    }
}

/// Where the feet go: shown as a diagram next to the stance steps and under every drill demo.
public enum StanceGuide {
    /// Feet across the board, from the nose: the front foot over the front truck's bolts (or up to 2 cm behind),
    /// the back foot just in front of the back truck's bolts. Positions along the deck, 0 = tail end, 1 = nose end.
    public static let frontFoot = 0.72
    public static let backFoot = 0.27
    /// Truck bolt positions along the deck.
    public static let frontTruck = 0.76
    public static let backTruck = 0.24
    /// Foot angles toward the nose, in degrees.
    public static let frontFootAngle = 18.0
    public static let backFootAngle = 6.0

    public static let points: [LocalizedText] = [
        LocalizedText(en: "Front foot (left if you ride regular): over the front truck's bolts, or up to 2 cm behind them.",
                      zhTW: "前腳（regular 是左腳）：放在前輪架的橋釘上方，或往後最多 2 公分。"),
        LocalizedText(en: "Back foot (right if you ride regular): just in front of the back truck's bolts.",
                      zhTW: "後腳（regular 是右腳）：放在後輪架橋釘的前方附近。"),
        LocalizedText(en: "Feet about shoulder width apart, front foot angled 15–20° toward the nose.",
                      zhTW: "雙腳約與肩同寬，前腳朝板頭方向轉 15–20°。"),
        LocalizedText(en: "Knees slightly bent, weight between your feet.",
                      zhTW: "膝蓋微彎，重心放在雙腳之間。"),
    ]

    public static let warning = LocalizedText(
        en: "Not on the nose: it dips, the front wheels can lock, and you get thrown forward. Over the bolts, heel or toe pressure turns the truck directly and steadily.",
        zhTW: "不要踩在板頭：板頭會下壓，前輪可能突然卡住，人會往前飛出去。踩在橋釘附近，腳跟或腳尖施力時輪架才會直接、穩定地轉向。")
}
