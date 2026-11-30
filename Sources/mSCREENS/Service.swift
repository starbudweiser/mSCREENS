import ServiceManagement

/// Service de session. Deux déclarations dans le paquet : « agent » (macOS relance l'appli après un arrêt sur erreur)
/// et « login » (lancement à l'ouverture de session seulement). « Quitter » ne provoque aucune relance.
enum Service {
    private static func service(_ kind: String) -> SMAppService {
        SMAppService.agent(plistName: "\(Bundle.main.bundleIdentifier ?? "com.starbudweiser.mSCREENS").\(kind).plist")
    }

    private static var all: [SMAppService] { [service("agent"), service("login")] }
    static var isOn: Bool { all.contains { $0.status == .enabled || $0.status == .requiresApproval } }
    static var needsApproval: Bool { all.contains { $0.status == .requiresApproval } }

    static func set(_ on: Bool, relaunch: Bool) throws {
        let wanted = on ? service(relaunch ? "agent" : "login") : nil
        for item in all where item != wanted && (item.status == .enabled || item.status == .requiresApproval) {
            try item.unregister()
        }
        if let wanted, wanted.status != .enabled, wanted.status != .requiresApproval { try wanted.register() }
    }

    static func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}
