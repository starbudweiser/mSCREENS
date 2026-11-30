import mSCREENSCore
import SwiftUI

/// Page « Résolutions ».
struct ResolutionView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var modes: ResolutionController

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.resolutions"), detail: L("modes.detail")) {}
            if let seconds = modes.countdown {
                Box(title: "") {
                    Opt(title: L("modes.confirm"), small: L("confirm.detail", seconds)) {
                        Button(L("confirm.revert")) { modes.revert() }.buttonStyle(Btn())
                        Button(L("confirm.keep")) { modes.keep() }.buttonStyle(Btn(primary: true))
                    }
                }
            }
            if modes.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
            tables
            ForEach(modes.screens.filter { !$0.isMain }) { screen in
                HStack(alignment: .top, spacing: M.gap) {
                    rotation(screen)
                    if screen.id == modes.screens.first(where: { !$0.isMain })?.id { hiDPI }
                    else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            virtual
        }
        .onAppear { modes.refresh(model.displays) }
    }

    private var tables: some View {
        let items = Array(modes.screens.enumerated())
        let rows = stride(from: 0, to: items.count, by: 2).map { Array(items[$0 ..< min($0 + 2, items.count)]) }
        return VStack(spacing: M.gap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: M.gap) {
                    ForEach(row, id: \.element.id) { index, screen in
                        table(screen, color: Theme.screenColors[index % Theme.screenColors.count])
                    }
                    if row.count == 1 { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
            }
        }
    }

    /// Quatre lignes visibles ; les autres défilent dans la boîte.
    private func table(_ screen: ModeScreen, color: Color) -> some View {
        Box(title: screen.name, dot: color, detail: { EmptyView() }) {
            ModeRow(cells: [L("table.resolution"), L("table.frequency"), ""], header: true)
            ScrollView {
                VStack(spacing: 0) {
                    // « native » une seule fois : sur la première ligne à la définition de la dalle.
                    let panel = screen.rows.first { $0.native && !$0.hiDPI }
                    ForEach(screen.rows, id: \.self) { mode in
                        let current = screen.current.map(mode.same) ?? false
                        Button { modes.setMode(mode, of: screen.id) } label: {
                            ModeRow(cells: ["\(mode.width) × \(mode.height)", L("modes.hertz", Int(mode.refresh.rounded()))],
                                    current: current, native: mode == panel, hiDPI: mode.hiDPI)
                        }
                        .buttonStyle(.plain)
                        .allowsHitTesting(!current && modes.countdown == nil && model.countdown == nil)
                        .accessibilityAddTraits(current ? .isSelected : [])
                    }
                }
            }
            .frame(height: 4 * ModeRow.height)
        }
    }

    private func rotation(_ screen: ModeScreen) -> some View {
        Box(title: L("modes.rotation", ScreenName.short(screen.name)), fill: true) {
            HStack(spacing: 6) {
                ForEach([0, 90, 180, 270], id: \.self) { degrees in
                    Button("\(degrees)°") { modes.setRotation(degrees, of: screen.id) }
                        .buttonStyle(Btn(primary: screen.rotation == degrees))
                        .disabled(!screen.canRotate || modes.countdown != nil || model.countdown != nil)
                        .accessibilityAddTraits(screen.rotation == degrees ? .isSelected : [])
                }
            }
            .opacity(screen.canRotate ? 1 : 0.45)
            .padding(.bottom, 4)
            Opt(title: L("modes.rotation.confirm"), small: L("modes.rotation.confirm.detail")) {
                Switch(label: L("modes.rotation.confirm"), isOn: $modes.confirmRotation)
            }
        }
    }

    // MARK: Pas encore essayé

    private var hiDPI: some View {
        Box(title: L("modes.hidpi"), fill: true, detail: { Tag(text: L("modes.soon")) }) {
            Opt(title: L("modes.hidpi.enable"), small: L("modes.hidpi.detail")) {
                Switch(label: L("modes.hidpi.enable"), isOn: .constant(false))
            }
            .opacity(0.45).disabled(true)
        }
    }

    private var virtual: some View {
        let other = modes.screens.first { !$0.isMain }.map { ScreenName.short($0.name) } ?? ""
        let main = modes.screens.first(where: \.isMain).map { ScreenName.short($0.name) } ?? ""
        return Box(title: L("modes.virtual"), detail: { Tag(text: L("modes.soon")) }) {
            VStack(spacing: 0) {
                Opt(title: L("modes.virtual.create"), small: L("modes.virtual.create.detail")) {
                    Button(L("modes.virtual.button")) {}.buttonStyle(Btn())
                }
                Sep()
                Opt(title: L("modes.off", other), small: L("modes.off.detail", main)) {
                    Button(L("modes.off.button")) {}.buttonStyle(Btn())
                }
            }
            .opacity(0.45).disabled(true)
        }
    }
}

/// Ligne du tableau des modes : résolution, fréquence, étiquette.
private struct ModeRow: View {
    static let height: CGFloat = 28
    var cells: [String]
    var header = false
    var current = false
    var native = false
    var hiDPI = false

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(cells.prefix(2).enumerated()), id: \.offset) { _, cell in
                Text(cell).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
            }
            HStack {
                if hiDPI { Tag(text: "HiDPI", color: Theme.okText) } else if native { Text(L("modes.native")) }
            }
            .frame(width: 72, alignment: .leading).padding(.horizontal, 6)
        }
        .font(.system(size: header ? 11 : 13, weight: header || current ? .semibold : .regular))
        .foregroundStyle(header ? Theme.text2 : Theme.text)
        .frame(height: header ? 24 : ModeRow.height)
        .background(current ? Theme.selected : .clear)
        .overlay(alignment: .top) { if !header { Sep() } }
        .contentShape(Rectangle())
    }
}
