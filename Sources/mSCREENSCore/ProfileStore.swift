import Foundation

/// Profils enregistrés dans un fichier JSON.
public struct ProfileStore: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }

    /// Fichier absent : aucun profil. Fichier illisible : il est mis de côté, jamais écrasé.
    public func load() -> [Profile] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        if let profiles = try? JSONDecoder().decode([Profile].self, from: data) { return profiles }
        let aside = url.deletingPathExtension().appendingPathExtension("illisible-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: url, to: aside)
        return []
    }

    public func save(_ profiles: [Profile]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(profiles).write(to: url, options: .atomic)
    }

    /// Profil automatique à appliquer quand l'ensemble des écrans vient de changer.
    public static func automatic(in profiles: [Profile], for displays: [DisplayInfo]) -> Profile? {
        profiles.first { $0.automatic && $0.arrangement.matches(displays) && !$0.arrangement.isApplied(to: displays) }
    }
}
