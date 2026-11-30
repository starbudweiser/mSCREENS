import ServiceManagement

/// Service de session : mSCREENS se lance à l'ouverture de session et macOS le relance s'il s'arrête sur une erreur.
/// « Quitter » termine normalement et ne provoque aucune relance.
enum Service {
    private static var agent: SMAppService {
        SMAppService.agent(plistName: "\(Bundle.main.bundleIdentifier ?? "com.starbudweiser.mSCREENS").agent.plist")
    }

    static var isOn: Bool { agent.status == .enabled || agent.status == .requiresApproval }
    static var needsApproval: Bool { agent.status == .requiresApproval }

    static func set(_ on: Bool) throws {
        if on { try agent.register() } else { try agent.unregister() }
    }

    static func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}
