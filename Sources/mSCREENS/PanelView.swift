import SwiftUI

/// Panneau sous l'icône de la barre de menus (maquette, « Icône réduite ») : 320 pt, rayon 12, boîtes et pastilles.
/// Le nom de l'appli y reste en texte normal.
struct PanelView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var image: ImageController
    @ObservedObject var wide: WideController
    @ObservedObject var bar: BarController
    var open: (Page) -> Void
    var about: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(image.screens.enumerated()), id: \.element.id) { index, screen in
                PanelBox(title: screen.name, dot: Theme.screenColors[index % Theme.screenColors.count]) {
                    slider(screen, .brightness, L("panel.brightness"))
                    if screen.value(.volume) != nil { slider(screen, .volume, L("image.volume")) }
                }
            }
            HStack(spacing: 6) {
                let ready = model.profiles.filter { $0.arrangement.matches(model.displays) }
                if ready.isEmpty {
                    Button(L("panel.noProfile")) { open(.profiles) }.buttonStyle(Btn())
                }
                ForEach(ready.prefix(4)) { profile in
                    Button(profile.name) { model.apply(profile) }
                        .buttonStyle(Btn(primary: profile.id == model.activeProfile?.id))
                }
            }
            PanelBox(title: L("panel.quick")) {
                Opt(title: L("panel.wide")) { Switch(label: L("panel.wide"), isOn: $wide.enabled) }
                Sep()
                if bar.signalHidden && bar.hiddenTotal > 0 {
                    Opt(title: L("panel.hidden", bar.hiddenTotal)) {
                        Button(L("panel.show")) { bar.showHidden() }.buttonStyle(Btn())
                    }
                    Sep()
                }
                ForEach(bar.stuck) { tip in
                    Opt(title: L("panel.tooltip", BarController.name(tip.owner))) {
                        if BarController.canRelaunch(tip.owner) {
                            Button(L("bar.relaunch")) { bar.relaunch(tip.owner) }.buttonStyle(Btn())
                        }
                    }
                    Sep()
                }
                Opt(title: L("panel.correct")) { Switch(label: L("panel.correct"), isOn: $model.resyncEnabled) }
                Sep()
                Opt(title: L("menus.now")) {
                    Button(L("panel.run")) { model.resync.run(manual: true) }.buttonStyle(Btn())
                }
            }
            PanelBox(title: "") {
                line(L("panel.open"), "⌘O") { open(.disposition) }.keyboardShortcut("o")
                Sep()
                line(L(model.suspended ? "panel.resume" : "panel.suspend"), model.suspended ? "▶" : "⏸") { model.suspended.toggle() }
                Sep()
                line(L("about.menu"), "ⓘ") { about() }
                Sep()
                line(L("menu.quit"), "⌘Q") { NSApp.terminate(nil) }.keyboardShortcut("q")
            }
        }
        .padding(12)
        .frame(width: 320)
        .font(.system(size: 13))
        .foregroundStyle(Theme.text)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1).allowsHitTesting(false))
    }

    private func slider(_ screen: ImageScreen, _ setting: ImageSetting, _ title: String) -> some View {
        SliderRow(title: title, value: screen.value(setting), labelWidth: 62, valueWidth: 44, padding: 2) {
            image.set(setting, of: screen.id, to: $0)
        }
    }

    private func line(_ text: String, _ key: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(text)
                Spacer()
                Text(key).font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 11).padding(.vertical, 5)
                    .background(Theme.control, in: RoundedRectangle(cornerRadius: 8))
            }
            .padding(.vertical, 4.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// `.pop .box` : boîte à marge de 9 pt.
private struct PanelBox<Content: View>: View {
    var title: String
    var dot: Color?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !title.isEmpty {
                HStack(spacing: 6) {
                    if let dot { Circle().fill(dot).frame(width: 9, height: 9) }
                    Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44).lineLimit(1)
                }
                .foregroundStyle(Theme.text2)
                .padding(.bottom, 7)
            }
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1).allowsHitTesting(false))
    }
}
