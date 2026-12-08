import Foundation

/// Supported content languages.
public enum Language: String, Codable, CaseIterable, Sendable {
    case en
    case zhTW = "zh-TW"

    /// Picks zh-TW for any Chinese preferred language, English otherwise.
    public static func preferred(_ preferredLanguages: [String] = Locale.preferredLanguages) -> Language {
        preferredLanguages.first?.hasPrefix("zh") == true ? .zhTW : .en
    }
}

/// A piece of content text in every supported language.
public struct LocalizedText: Codable, Equatable, Hashable, Sendable {
    public var en: String
    public var zhTW: String

    public init(en: String, zhTW: String) {
        self.en = en
        self.zhTW = zhTW
    }

    public subscript(language: Language) -> String {
        switch language {
        case .en: en
        case .zhTW: zhTW
        }
    }

    /// Text in the device's preferred language.
    public var current: String { self[.preferred()] }

    enum CodingKeys: String, CodingKey {
        case en
        case zhTW = "zh-TW"
    }
}

/// A list of strings in every supported language (e.g. lesson steps).
public struct LocalizedList: Codable, Equatable, Hashable, Sendable {
    public var en: [String]
    public var zhTW: [String]

    public init(en: [String], zhTW: [String]) {
        self.en = en
        self.zhTW = zhTW
    }

    public subscript(language: Language) -> [String] {
        switch language {
        case .en: en
        case .zhTW: zhTW
        }
    }

    public var current: [String] { self[.preferred()] }

    /// No items in any language.
    public static let empty = LocalizedList(en: [], zhTW: [])

    enum CodingKeys: String, CodingKey {
        case en
        case zhTW = "zh-TW"
    }
}
