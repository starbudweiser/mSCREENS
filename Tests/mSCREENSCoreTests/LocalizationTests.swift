import Foundation
import Testing

private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

private func strings(_ lang: String) -> [String: String] {
    let url = root.appendingPathComponent("Resources/\(lang).lproj/Localizable.strings")
    return NSDictionary(contentsOf: url) as? [String: String] ?? [:]
}

@Suite struct LocalizationTests {
    @Test func fourLanguagesShareTheSameKeysAndPlaceholders() throws {
        let french = strings("fr")
        #expect(french.count > 50)
        let pattern = try NSRegularExpression(pattern: "%(?:\\.[0-9]|02)?[@df]")
        func placeholders(_ s: String) -> [String] {
            pattern.matches(in: s, range: NSRange(location: 0, length: s.utf16.count)).map { (s as NSString).substring(with: $0.range) }
        }
        for lang in ["en", "es", "it"] {
            let other = strings(lang)
            #expect(Set(other.keys) == Set(french.keys), "\(lang)")
            for (key, value) in french {
                #expect(placeholders(other[key] ?? "") == placeholders(value), "\(lang) \(key)")
            }
        }
    }

    /// Toute clé écrite dans le code existe dans les fichiers de langue.
    @Test func everyKeyUsedInTheSourcesExists() throws {
        let keys = Set(strings("fr").keys)
        let folder = root.appendingPathComponent("Sources/mSCREENS")
        let pattern = try NSRegularExpression(pattern: "(?:\\bL\\(|\\b(?:add|item)\\()\"([a-z]+\\.[A-Za-z.]+)\"")
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" && !["Updater.swift", "UpdaterView.swift", "Socle.swift"].contains(file.lastPathComponent) {
            let source = try String(contentsOf: file, encoding: .utf8)
            for match in pattern.matches(in: source, range: NSRange(location: 0, length: source.utf16.count)) {
                let key = (source as NSString).substring(with: match.range(at: 1))
                #expect(keys.contains(key), "\(file.lastPathComponent) : \(key)")
            }
        }
    }
}
