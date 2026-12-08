import Foundation

/// Supported content languages.
public enum Language: String, Codable, CaseIterable, Sendable {
    case en
    case zhTW = "zh-TW"

    /// User-defaults key of the language chosen in the app's settings. Missing or empty means "follow the device".
    public static let overrideKey = "appLanguage"

    /// The language chosen in the app's settings, if any; otherwise zh-TW for any Chinese preferred language, English otherwise.
    public static func preferred(
        _ preferredLanguages: [String] = Locale.preferredLanguages,
        defaults: UserDefaults = .standard
    ) -> Language {
        if let chosen = defaults.string(forKey: overrideKey).flatMap(Language.init(rawValue:)) {
            return chosen
        }
        return preferredLanguages.first?.hasPrefix("zh") == true ? .zhTW : .en
    }

    /// The locale UI strings are looked up in.
    public var localeIdentifier: String {
        switch self {
        case .en: "en"
        case .zhTW: "zh-Hant"
        }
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
