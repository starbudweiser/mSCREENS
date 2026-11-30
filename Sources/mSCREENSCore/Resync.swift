import Foundation

/// Position d'une icône de barre de menus : là où macOS la dessine et là où son appli la croit.
public struct IconPosition: Equatable, Sendable, Identifiable {
    public var app: String
    public var shownMidX: Double
    public var believedMidX: Double
    public var id: String { "\(app)-\(Int(shownMidX))" }
    public var offset: Double { believedMidX - shownMidX }

    public init(app: String, shownMidX: Double, believedMidX: Double) {
        self.app = app; self.shownMidX = shownMidX; self.believedMidX = believedMidX
    }
}

public enum Resync {
    /// En dessous, il s'agit d'une icône à largeur variable (texte qui change), pas d'un décalage gênant.
    public static let threshold = 60.0

    public static func desynced(_ icons: [IconPosition]) -> [IconPosition] {
        icons.filter { abs($0.offset) > threshold }
    }
}

/// Décide quand vérifier la barre : après un changement d'écran actif resté stable, sans recommencer trop vite.
public struct ResyncTrigger: Sendable {
    public var settle: TimeInterval
    public var cooldown: TimeInterval
    private var screen: String?
    private var changedAt: TimeInterval?
    private var lastRun: TimeInterval = -.infinity

    public init(settle: TimeInterval = 1.0, cooldown: TimeInterval = 5.0) {
        self.settle = settle; self.cooldown = cooldown
    }

    /// Événement qui justifie une vérification sans changement d'écran (réveil, écrans rebranchés).
    public mutating func force(now: TimeInterval) { changedAt = now }

    /// À appeler régulièrement avec l'écran actif. Vrai une seule fois par changement.
    public mutating func shouldRun(activeScreen: String, now: TimeInterval) -> Bool {
        if let screen, screen != activeScreen { changedAt = now }
        screen = activeScreen
        guard let changedAt, now - changedAt >= settle, now - lastRun >= cooldown else { return false }
        self.changedAt = nil
        lastRun = now
        return true
    }
}
