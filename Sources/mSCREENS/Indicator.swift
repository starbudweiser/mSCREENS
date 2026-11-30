import AppKit
import SwiftUI

/// Petite carte en bas de l'écran réglé : nom, jauge, pourcentage. Elle ne prend ni clic ni focus.
@MainActor
final class Indicator {
    private var panels: [String: NSPanel] = [:]
    private var timers: [String: Timer] = [:]

    func show(_ screen: ImageScreen, _ setting: ImageSetting, _ value: Int) {
        guard let target = NSScreen.screens.first(where: { Displays.number($0) == screen.number }) else { return }
        let host = NSHostingView(rootView: IndicatorCard(screen: screen.name, setting: L("image.\(setting.rawValue)"), value: value))
        let size = host.fittingSize
        let panel = panels[screen.id] ?? {
            let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = .statusBar
            panel.ignoresMouseEvents = true
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.isReleasedWhenClosed = false
            panels[screen.id] = panel
            return panel
        }()
        panel.contentView = host
        let area = target.visibleFrame
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.minY + 80, width: size.width, height: size.height),
                       display: true)
        panel.orderFrontRegardless()
        timers[screen.id]?.invalidate()
        let timer = Timer(timeInterval: 1.5, repeats: false) { [weak panel] _ in
            MainActor.assumeIsolated { panel?.orderOut(nil) }
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[screen.id] = timer
    }
}

struct IndicatorCard: View {
    var screen: String
    var setting: String
    var value: Int

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(screen.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44).lineLimit(1)
                Spacer(minLength: 12)
                Text(setting).font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(Theme.text2)
            HStack(spacing: 10) {
                Track(value: value)
                Text(L("percent", value)).font(.system(size: 13, weight: .bold)).monospacedDigit()
                    .frame(width: 44, alignment: .trailing)
            }
        }
        .padding(13)
        .frame(width: 280)
        .foregroundStyle(Theme.text)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1))
    }
}
