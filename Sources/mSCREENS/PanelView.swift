import SwiftUI

/// Panneau sous l'icône de la barre de menus (maquette, « Icône réduite ») : 320 pt, rayon 12, boîtes et pastilles.
/// Le nom de l'appli y reste en texte normal.
struct PanelView: View {
    @ObservedObject var model: AppModel
    var open: (Page) -> Void
    var about: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                let ready = model.profiles.filter { $0.arrangement.matches(model.displays) }
                if ready.isEmpty {
                    Button(L("panel.noProfile")) { open(.profiles) }.buttonStyle(Btn())
                }
                ForEach(ready.prefix(4)) { profile in
                    Button(profile.name) { model.apply(profile) }
                        .buttonStyle(Btn(primary: profile.arrangement.isApplied(to: model.displays)))
                }
            }
            PanelBox(title: L("panel.quick")) {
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
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !title.isEmpty {
                Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44).foregroundStyle(Theme.text2)
                    .padding(.bottom, 7)
            }
            content
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1).allowsHitTesting(false))
    }
}
