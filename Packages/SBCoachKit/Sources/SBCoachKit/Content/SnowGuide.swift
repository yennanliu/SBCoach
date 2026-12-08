import Foundation

/// What skateboard practice does and doesn't train for snowboarding, and how to start on snow.
/// Loaded from the bundled `snow-guide.json`.
public struct SnowGuide: Codable, Equatable, Sendable {
    /// Skills that carry over from the skateboard to the snowboard.
    public let transfers: LocalizedList
    /// Skills a skateboard can't train: they must be learned on snow.
    public let doesNotTransfer: LocalizedList
    /// What to do on the first day back on snow.
    public let firstDayOnSnow: LocalizedList

    public init(transfers: LocalizedList, doesNotTransfer: LocalizedList, firstDayOnSnow: LocalizedList) {
        self.transfers = transfers
        self.doesNotTransfer = doesNotTransfer
        self.firstDayOnSnow = firstDayOnSnow
    }

    /// The guide shipped with the app.
    public static let bundled: SnowGuide = {
        guard let url = Bundle.module.url(forResource: "snow-guide", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let guide = try? JSONDecoder().decode(SnowGuide.self, from: data)
        else { fatalError("snow-guide.json is missing or invalid") }
        return guide
    }()
}
