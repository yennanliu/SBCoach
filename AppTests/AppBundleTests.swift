import Foundation
import ImageIO
import Testing
@testable import SBCoach

/// Checks on the built app bundle that App Store Connect would otherwise reject at upload or review
/// (see doc/ios-onboarding.md), plus translation coverage of the UI strings.
@Suite struct AppBundleTests {
    let info = Bundle.main.infoDictionary ?? [:]

    @Test func identityAndVersion() throws {
        #expect(Bundle.main.bundleIdentifier == "app.sbcoach.SBCoach")
        let version = try #require(info["CFBundleShortVersionString"] as? String)
        #expect(version.range(of: #"^\d+\.\d+(\.\d+)?$"#, options: .regularExpression) != nil, "marketing version \(version)")
        let build = try #require(info["CFBundleVersion"] as? String)
        #expect(Int(build) != nil, "build number \(build) must be an integer that goes up with every upload")
        #expect(info["CFBundleDisplayName"] as? String == "SBCoach")
        // iPhone 6s / 6s Plus and newer (they update to iOS 15). Lower is not possible with Xcode 27.
        #expect(info["MinimumOSVersion"] as? String == "15.0")
    }

    @Test func motionUsageIsExplained() {
        let text = info["NSMotionUsageDescription"] as? String ?? ""
        #expect(text.count > 20, "CoreMotion without a usage string crashes on device and is rejected in review")
    }

    /// Without it, every upload waits on the export-compliance question in App Store Connect.
    @Test func exportComplianceIsDeclared() {
        #expect(info["ITSAppUsesNonExemptEncryption"] as? Bool == false)
    }

    /// Guideline 5.1.1(i): the privacy policy must be linked from inside the app, not only from the store.
    /// About links to it, and to the support page (both served from site/ by GitHub Pages).
    @Test func privacyPolicyIsLinked() throws {
        #expect(AppLinks.privacyPolicy.scheme == "https")
        #expect(AppLinks.support.scheme == "https")
        let listing = Self.sourceRoot.appendingPathComponent("fastlane/metadata/en-US/privacy_url.txt")
        let storeURL = try String(contentsOf: listing, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(storeURL == AppLinks.privacyPolicy.absoluteString, "the app and the App Store listing link the same policy")
    }

    @Test func privacyManifestIsBundled() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
                               "App Store Connect requires a privacy manifest")
        let manifest = try #require(NSDictionary(contentsOf: url) as? [String: Any])
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        let apis = manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
        #expect(apis.contains { $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults" },
                "the app uses UserDefaults (@AppStorage), a required-reason API")
    }

    @Test func appIconAndLocalizationsAreBundled() {
        let icons = (info["CFBundleIcons"] as? [String: Any])?["CFBundlePrimaryIcon"] as? [String: Any]
        #expect(icons?["CFBundleIconName"] as? String == "AppIcon")
        #expect(Bundle.main.localizations.contains("zh-Hant"))
        #expect(Bundle.main.localizations.contains("en"))
    }

    /// App Store Connect rejects an app icon with an alpha channel (ITMS-90717), even a fully opaque one.
    @Test func appIconHasNoAlphaChannel() throws {
        let url = Self.sourceRoot.appendingPathComponent("App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 1024 && image.height == 1024)
        #expect([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo),
                "AppIcon.png has an alpha channel: regenerate it with scripts/make-icon.swift")
    }

    /// The repo, read from the Simulator (it can see the Mac's file system).
    static let sourceRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    /// Every UI string in the catalog has a Traditional Chinese translation.
    @Test func everyUIStringIsTranslated() throws {
        // The Simulator can read the source tree, so check the string catalog itself.
        let url = Self.sourceRoot.appendingPathComponent("App/Resources/Localizable.xcstrings")
        let catalog = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        #expect(strings.count > 50)
        var missing: [String] = []
        for (key, entry) in strings where entry["shouldTranslate"] as? Bool != false {
            let zh = (entry["localizations"] as? [String: Any])?["zh-Hant"] as? [String: Any]
            let unit = zh?["stringUnit"] as? [String: Any]
            let translated = unit?["state"] as? String == "translated" || zh?["variations"] != nil
            if !translated { missing.append(key) }
        }
        #expect(missing.isEmpty, "untranslated: \(missing.sorted())")
    }
}
