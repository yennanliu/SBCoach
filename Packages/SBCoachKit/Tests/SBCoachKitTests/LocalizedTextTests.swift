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
