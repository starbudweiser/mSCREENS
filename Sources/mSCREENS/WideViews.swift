import mSCREENSCore
import SwiftUI

/// Page « Large + Portrait ».
struct WideView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var wide: WideController
    @State private var editing: String?
    @State private var adding = false

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.wide"), detail: L("wide.detail")) {}
            HStack(alignment: .top, spacing: M.gap) {
                passage
                zones
            }
            .fixedSize(horizontal: false, vertical: true)
            rulesBox
            brandText(L("wide.note")).font(.system(size: 12)).foregroundStyle(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 13).padding(.vertical, 9)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
    }

    // MARK: Passage du curseur

    private var passage: some View {
        Box(title: L("wide.passage"), note: L("wide.physical"), fill: true) {
            PhysicalCanvas(wide: wide).frame(height: 190)
            option("wide.align", "wide.align.detail", $wide.settings.pointer.align)
            Sep()
            option("wide.slide", "wide.slide.detail", $wide.settings.pointer.slide)
            Sep()
            option("wide.resist", "wide.resist.detail", $wide.settings.pointer.resist)
            SliderRow(title: L("wide.threshold"), value: wide.settings.pointer.threshold,
                      text: L("wide.pixels", wide.settings.pointer.threshold)) {
                wide.settings.pointer.threshold = max($0, 5)
            }
        }
    }

    private func option(_ title: String, _ detail: String, _ value: Binding<Bool>) -> some View {
        Opt(title: L(title), small: L(detail)) { Switch(label: L(title), isOn: value) }
    }

    // MARK: Zones

    private var zones: some View {
        Box(title: L("wide.zones.portrait"), note: L("wide.stacked"), fill: true) {
            thumbnails(ZoneLayout.portrait, selected: wide.settings.portrait) { wide.settings.portrait = $0 }
            Text(L("wide.zones.landscape").uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44)
                .foregroundStyle(Theme.text2).frame(height: 15).padding(.top, 14).padding(.bottom, 7)
            thumbnails(ZoneLayout.landscape, selected: wide.settings.landscape) { wide.settings.landscape = $0 }
            Opt(title: L("wide.snap"), small: L("wide.snap.detail")) {
                Switch(label: L("wide.snap"), isOn: $wide.settings.snap)
            }
            Sep()
            Opt(title: L("wide.send"), small: "⌃⌥→") { Switch(label: L("wide.send"), isOn: $wide.send) }
        }
    }

    private func thumbnails(_ layouts: [ZoneLayout], selected: ZoneLayout, pick: @escaping (ZoneLayout) -> Void) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(layouts, id: \.self) { layout in
                Button { pick(layout) } label: {
                    ZoneThumbnail(layout: layout, on: layout == selected)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("layout.\(layout.rawValue)"))
                .accessibilityAddTraits(layout == selected ? .isSelected : [])
            }
        }
        .padding(.top, 2)
        .padding(.horizontal, 2)
    }

    // MARK: Règles

    private var rulesBox: some View {
        Box(title: L("wide.rules"), note: L("wide.rules.when")) {
            TableRow(cells: [L("table.app"), L("table.screen"), L("table.zone")], header: true)
            if wide.rules.isEmpty {
                Text(L("wide.rules.empty")).foregroundStyle(Theme.text2).padding(.horizontal, 6).padding(.vertical, 5.5)
            }
            ForEach(wide.rules) { rule in
                TableRow(cells: [rule.name, screenName(rule.screenID), L("zone.\(rule.layout.rawValue).\(rule.zone)")])
                    .onTapGesture { editing = rule.id }
                    .accessibilityAddTraits(.isButton)
                    .popover(isPresented: Binding(get: { editing == rule.id }, set: { if !$0 { editing = nil } }),
                             arrowEdge: .bottom) {
                        RuleEditor(wide: wide, rule: rule) { editing = nil }
                    }
            }
            Button(L("wide.rules.add")) { adding = true }.buttonStyle(Btn()).padding(.top, 8)
                .popover(isPresented: $adding, arrowEdge: .bottom) {
                    RuleEditor(wide: wide, rule: nil) { adding = false }
                }
        }
    }

    private func screenName(_ id: String) -> String {
        wide.displays.first { $0.id == id }?.name ?? L("wide.rules.unplugged")
    }
}

/// `.z` : vignette d'une disposition, avec son nom.
private struct ZoneThumbnail: View {
    var layout: ZoneLayout
    var on: Bool

    var body: some View {
        let size = layout.stacked ? CGSize(width: 52, height: 92) : CGSize(width: 150, height: 63)
        VStack(spacing: 5) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8).fill(Theme.control)
                let inner = CGRect(x: 0, y: 0, width: size.width - 6, height: size.height - 6)
                ForEach(Array(layout.zones(in: inner).enumerated()), id: \.offset) { _, zone in
                    RoundedRectangle(cornerRadius: 4)
                        .fill((on ? Theme.screenColors[1] : Theme.text2).opacity(on ? 0.8 : 0.35))
                        // 3 pt entre deux zones.
                        .frame(width: zone.width - (layout.stacked || zone.maxX >= inner.maxX ? 0 : 3),
                               height: zone.height - (layout.stacked && zone.maxY < inner.maxY ? 3 : 0))
                        .offset(x: zone.minX + 3, y: zone.minY + 3)
                }
            }
            .frame(width: size.width, height: size.height)
            .overlay {
                if on { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.accent, lineWidth: 2).padding(-2) }
            }
            Text(L("layout.\(layout.rawValue)")).font(.system(size: 11.5)).foregroundStyle(Theme.text2)
        }
        .contentShape(Rectangle())
    }
}

/// Les écrans à leur taille réelle ; la barre verte marque les hauteurs communes. Un écran autre que le principal se
/// glisse de haut en bas pour reproduire sa place sur le bureau.
private struct PhysicalCanvas: View {
    @ObservedObject var wide: WideController
    @State private var dragging: (id: String, from: Double)?
    /// Échelle gardée pendant un glissement, pour que le dessin ne bouge pas sous le curseur.
    @State private var frozen: (scale: CGFloat, offset: CGFloat)?

    var body: some View {
        GeometryReader { proxy in
            let screens = wide.displays.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
            let top = screens.map { wide.tops[$0.id] ?? 0 }.min() ?? 0
            let bottom = screens.map { (wide.tops[$0.id] ?? 0) + Physical.height($0) }.max() ?? 1
            let widths = screens.map(Physical.width).reduce(0, +)
            let fit = min((proxy.size.width - 80 - CGFloat(max(screens.count - 1, 0)) * 8) / CGFloat(max(widths, 1)),
                          165 / CGFloat(max(bottom - top, 1)))
            let scale = frozen?.scale ?? fit
            let offset = frozen?.offset ?? (proxy.size.height - CGFloat(bottom - top) * fit) / 2 - CGFloat(top) * fit
            let total = CGFloat(widths) * scale + CGFloat(max(screens.count - 1, 0)) * 8
            let rects: [CGRect] = screens.indices.map { index in
                let before = screens.prefix(index).map(Physical.width).reduce(0, +)
                return CGRect(x: (proxy.size.width - total) / 2 + CGFloat(before) * scale + CGFloat(index) * 8,
                              y: offset + CGFloat(wide.tops[screens[index].id] ?? 0) * scale,
                              width: CGFloat(Physical.width(screens[index])) * scale,
                              height: CGFloat(Physical.height(screens[index])) * scale)
            }
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8).fill(Theme.bg)
                ForEach(Array(screens.enumerated()), id: \.element.id) { index, display in
                    let colorIndex = wide.displays.firstIndex { $0.id == display.id } ?? index
                    let color = Theme.screenColors[colorIndex % Theme.screenColors.count]
                    let rect = rects[index]
                    VStack(spacing: 1) {
                        Text(L(display.isPortrait ? "wide.screen.portrait" : "wide.screen.landscape"))
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.text)
                        Text(L("wide.centimetres", Physical.height(display) / 10))
                            .font(.system(size: 11.5)).foregroundStyle(Theme.text2)
                    }
                    .lineLimit(1).minimumScaleFactor(0.6).padding(3)
                    .frame(width: rect.width, height: rect.height)
                    .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 2))
                    .contentShape(Rectangle())
                    .offset(x: rect.minX, y: rect.minY)
                    .gesture(DragGesture(coordinateSpace: .global)
                        .onChanged { value in
                            guard !display.isMain else { return }
                            if dragging?.id != display.id {
                                dragging = (display.id, wide.tops[display.id] ?? 0)
                                frozen = (scale, offset)
                            }
                            wide.setTop(display.id, dragging!.from + Double(value.translation.height / scale))
                        }
                        .onEnded { _ in dragging = nil; frozen = nil })
                }
                ForEach(Array(rects.indices.dropLast()), id: \.self) { index in
                    let a = rects[index], b = rects[index + 1]
                    let from = max(a.minY, b.minY), to = min(a.maxY, b.maxY)
                    if to > from {
                        Capsule().fill(Theme.ok).frame(width: 6, height: to - from)
                            .offset(x: (a.maxX + b.minX) / 2 - 3, y: from)
                            .allowsHitTesting(false)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct RuleEditor: View {
    @ObservedObject var wide: WideController
    var rule: AppRule?
    var close: () -> Void
    @State private var app = ""
    @State private var screen = ""
    @State private var zone = ""

    /// Applications ouvertes, plus celle de la règle si elle ne l'est pas.
    private var apps: [(id: String, name: String)] {
        var list = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { (id: $0, name: app.localizedName ?? $0) } }
        if let rule, !list.contains(where: { $0.id == rule.bundleID }) { list.append((rule.bundleID, rule.name)) }
        return list.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var choices: [(tag: String, layout: ZoneLayout, index: Int)] {
        let portrait = wide.displays.first { $0.id == screen }?.isPortrait ?? false
        return (portrait ? ZoneLayout.portrait : ZoneLayout.landscape + [.full]).flatMap { layout in
            layout.weights.indices.map { ("\(layout.rawValue).\($0)", layout, $0) }
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            row("table.app") {
                Picker(L("table.app"), selection: $app) { ForEach(apps, id: \.id) { Text($0.name).tag($0.id) } }
            }
            row("table.screen") {
                Picker(L("table.screen"), selection: $screen) { ForEach(wide.displays) { Text($0.name).tag($0.id) } }
            }
            row("table.zone") {
                Picker(L("table.zone"), selection: $zone) {
                    ForEach(choices, id: \.tag) { choice in
                        Text("\(L("layout.\(choice.layout.rawValue)")) · \(L("zone.\(choice.tag)"))").tag(choice.tag)
                    }
                }
            }
            HStack {
                if let rule {
                    Button(L("profiles.delete")) { wide.rules.removeAll { $0.id == rule.id }; close() }.buttonStyle(Btn())
                }
                Spacer()
                Button(L("ok"), action: save).buttonStyle(Btn(primary: true))
                    .disabled(app.isEmpty || screen.isEmpty || zone.isEmpty)
            }
        }
        .font(.system(size: 13)).padding(13).frame(width: 320)
        .onAppear {
            app = rule?.bundleID ?? ""
            screen = rule?.screenID ?? wide.displays.first(where: \.isPortrait)?.id ?? wide.displays.first?.id ?? ""
            zone = rule.map { "\($0.layout.rawValue).\($0.zone)" } ?? choices.first?.tag ?? ""
        }
        .onChange(of: screen) {
            if !choices.contains(where: { $0.tag == zone }) { zone = choices.first?.tag ?? "" }
        }
    }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(L(title))
            Spacer()
            content().labelsHidden().frame(width: 210)
        }
    }

    private func save() {
        guard let choice = choices.first(where: { $0.tag == zone }), let name = apps.first(where: { $0.id == app })?.name
        else { return }
        let new = AppRule(bundleID: app, name: name, screenID: screen, layout: choice.layout, zone: choice.index)
        var rules = wide.rules.filter { $0.id != rule?.id && $0.id != new.id }
        let position = wide.rules.firstIndex { $0.id == rule?.id } ?? rules.count
        rules.insert(new, at: min(position, rules.count))
        wide.rules = rules
        close()
    }
}
