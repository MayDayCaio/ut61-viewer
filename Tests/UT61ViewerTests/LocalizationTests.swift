import Foundation
import Testing
@testable import UT61Viewer

private let localizationDir = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Resources/Localization")

private func strings(_ lang: String) throws -> [String: String] {
    let url = localizationDir.appendingPathComponent("\(lang).lproj/Localizable.strings")
    let data = try Data(contentsOf: url)
    return try #require(
        PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
    )
}

private func placeholders(_ s: String) -> [String] {
    let regex = try! NSRegularExpression(pattern: "%(lld|d|@)")
    return regex.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { (s as NSString).substring(with: $0.range) }
}

@Test(arguments: ["es", "pt-BR"])
func translationHasSameKeysAsEnglish(_ lang: String) throws {
    let english = try strings("en")
    let other = try strings(lang)
    #expect(Set(other.keys) == Set(english.keys))
}

@Test(arguments: ["en", "es", "pt-BR"])
func translationKeepsPlaceholders(_ lang: String) throws {
    for (key, value) in try strings(lang) {
        #expect(placeholders(key) == placeholders(value), "\(lang): \(key)")
    }
}

@Test func everyModeTitleIsTranslated() throws {
    let english = try strings("en")
    for title in ModeInfo.allTitles {
        #expect(english[title] != nil, "missing mode title: \(title)")
    }
}
