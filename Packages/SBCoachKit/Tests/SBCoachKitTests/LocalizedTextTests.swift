import Foundation
import Testing
@testable import SBCoachKit

@Test func preferredLanguagePicksChineseForAnyZhVariant() {
    #expect(Language.preferred(["zh-Hant-TW"]) == .zhTW)
    #expect(Language.preferred(["zh-TW"]) == .zhTW)
    #expect(Language.preferred(["en-US", "zh-TW"]) == .en)
    #expect(Language.preferred([]) == .en)
}

@Test func localizedTextDecodesZhTWKey() throws {
    let json = #"{"en":"Edge change","zh-TW":"換刃"}"#
    let text = try JSONDecoder().decode(LocalizedText.self, from: Data(json.utf8))
    #expect(text[.en] == "Edge change")
    #expect(text[.zhTW] == "換刃")
}

@Test func riderProfileRoundTrips() throws {
    let profile = RiderProfile(stance: .goofy, board: .regular, mount: .board)
    let data = try JSONEncoder().encode(profile)
    #expect(try JSONDecoder().decode(RiderProfile.self, from: data) == profile)
}

@Test func chosenLanguageOverridesTheDevice() throws {
    let defaults = try #require(UserDefaults(suiteName: "LocalizedTextTests.override"))
    defer { defaults.removePersistentDomain(forName: "LocalizedTextTests.override") }

    #expect(Language.preferred(["en-US"], defaults: defaults) == .en)
    defaults.set(Language.zhTW.rawValue, forKey: Language.overrideKey)
    #expect(Language.preferred(["en-US"], defaults: defaults) == .zhTW)
    defaults.set(Language.en.rawValue, forKey: Language.overrideKey)
    #expect(Language.preferred(["zh-Hant-TW"], defaults: defaults) == .en)
    defaults.set("", forKey: Language.overrideKey)  // "follow the device"
    #expect(Language.preferred(["zh-Hant-TW"], defaults: defaults) == .zhTW)
}
