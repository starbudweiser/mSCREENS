import ApplicationServices
import Combine
import mSCREENSCore
import SwiftUI

func openAccessibilitySettings() {
    // La demande inscrit mSCREENS dans la liste, puis on ouvre le volet des réglages.
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
        NSWorkspace.shared.open(url)
    }
}

private func openInputMonitoringSettings() {
    _ = CGRequestListenEventAccess()
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
        NSWorkspace.shared.open(url)
    }
}

private struct Permission: View {
    var trusted: Bool

    var body: some View {
        if trusted { Tag(text: L("perm.granted"), color: Theme.okText) }
        else { Button(L("perm.open")) { openAccessibilitySettings() }.buttonStyle(Btn()) }
    }
}

/// Ligne de tableau (`td`) : colonnes à parts égales, filet au-dessus, fond pour la ligne courante.
struct TableRow: View {
    var cells: [String]
    var header = false
    var current = false

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                Text(cell).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
            }
        }
        .font(.system(size: header ? 11 : 13, weight: header || current ? .semibold : .regular))
        .foregroundStyle(header ? Theme.text2 : Theme.text)
        .padding(.vertical, 5.5)
        .background(current ? Theme.selected : .clear)
        .overlay(alignment: .top) { if !header { Sep() } }
        .contentShape(Rectangle())
    }
}

struct MenusView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var resync: MenuResync
    @ObservedObject var bar: BarController
    @State private var trusted = MenuBarInspector.trusted
    private let refresh = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.menus"), detail: L("menus.detail")) {}
            HStack(alignment: .top, spacing: M.gap) {
                misplaced
                tooltips
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: M.gap) {
                dock
                menuBar
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear { update() }
        .onReceive(refresh) { _ in update() }
    }

    private func update() {
        trusted = MenuBarInspector.trusted
        if model.watchMenus, !model.suspended { resync.refresh() }
        bar.readTooltips()
        // La page ouverte relit aussi les icônes masquées.
        if bar.signalHidden { bar.scanHidden() }
    }

    private var misplaced: some View {
        Box(title: L("menus.card"), fill: true, detail: {
            Tag(text: resync.detections.isEmpty ? L("menus.tag.none") : L("menus.tag.count", resync.detections.count),
                color: resync.detections.isEmpty ? Theme.okText : Theme.warn)
        }) {
            Opt(title: L("menus.watch"),
                small: resync.detections.first.map { L("menus.measured", Int($0.offset)) } ?? L("menus.measured.none")) {
                Switch(label: L("menus.watch"), isOn: $model.watchMenus)
            }
            Sep()
            Opt(title: L("menus.auto"), small: L("menus.auto.detail")) {
                Switch(label: L("menus.auto"), isOn: $model.resyncEnabled)
            }
            if !trusted {
                Sep()
                Opt(title: L("perm.accessibility"), small: L("menus.permission.detail")) { Permission(trusted: false) }
            }
            if !resync.detections.isEmpty {
                TableRow(cells: [L("table.app"), L("table.offset"), L("table.last")], header: true).padding(.top, 8)
                ForEach(resync.detections) { d in
                    TableRow(cells: [d.app, L("table.points", Int(d.offset)), d.date.formatted(date: .omitted, time: .shortened)])
                }
            }
        }
    }

    private var tooltips: some View {
        Box(title: L("bar.tooltips"), fill: true, detail: {
            Tag(text: bar.stuck.isEmpty ? L("bar.tooltips.tag.none") : L("bar.tooltips.tag.count", bar.stuck.count),
                color: bar.stuck.isEmpty ? Theme.okText : Theme.warn)
        }) {
            if bar.stuck.isEmpty {
                Opt(title: L("bar.tooltips.none"), small: L("bar.tooltips.help")) {}
            }
            ForEach(bar.stuck) { tip in
                if tip.id != bar.stuck.first?.id { Sep() }
                let name = BarController.name(tip.owner)
                Opt(title: name,
                    small: L("bar.tooltips.since", tip.since.formatted(date: .omitted, time: .shortened))) {
                    if BarController.canRelaunch(tip.owner) {
                        Button(L("bar.relaunch")) { bar.relaunch(tip.owner) }.buttonStyle(Btn())
                    }
                }
            }
            if bar.relaunchFailed {
                Text(L("bar.relaunch.failed")).font(.system(size: 11.5)).foregroundStyle(Theme.warn)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
            }
        }
    }

    private var dock: some View {
        let main = ScreenName.short(model.displays.first(where: \.isMain)?.name ?? "")
        let portrait = model.displays.contains { !$0.isMain && $0.isPortrait }
        let title = L("bar.dock.lock", main)
        return Box(title: L("bar.dock"), fill: true) {
            Opt(title: title, small: L(portrait ? "bar.dock.lock.portrait" : "bar.dock.lock.others")) {
                Switch(label: title, isOn: $bar.dock.locked)
            }
            Sep()
            Opt(title: L("bar.dock.option")) { Switch(label: L("bar.dock.option"), isOn: $bar.dock.allowOption) }
        }
    }

    private var menuBar: some View {
        let narrow = model.displays.map(\.width).min() ?? 0
        let counts = bar.hidden.map { L("bar.hidden.count", $0.total, $0.portrait ? L("bar.portrait") : $0.name) }
        return Box(title: L("bar.menubar"), fill: true) {
            Opt(title: L("bar.signal"),
                small: bar.signalHidden && !counts.isEmpty ? counts.joined(separator: ", ")
                    : L("bar.signal.detail", narrow)) {
                Switch(label: L("bar.signal"), isOn: $bar.signalHidden)
            }
            Sep()
            Opt(title: L("bar.shortcut"), small: L("bar.shortcut.detail")) {
                Switch(label: L("bar.shortcut"), isOn: $bar.shortcut)
            }
        }
    }
}

struct ProfilesView: View {
    @ObservedObject var model: AppModel
    @State private var naming = false
    @State private var name = ""
    @State private var selected: UUID?
    @State private var deleting = false

    private var profile: Profile? {
        model.profiles.first { $0.id == selected } ?? model.activeProfile ?? model.profiles.first
    }

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.profiles"), detail: L("profiles.detail")) {
                Button(L("profiles.save")) { name = ""; naming = true }.buttonStyle(Btn(primary: true))
                    .popover(isPresented: $naming, arrowEdge: .bottom) { namingForm }
            }
            if model.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
            Box(title: L("profiles.list")) {
                TableRow(cells: [L("table.name"), L("image.brightness"), L("table.inputs"), L("table.zones"), L("table.trigger")], header: true)
                if model.profiles.isEmpty {
                    Text(L("profiles.empty")).foregroundStyle(Theme.text2).padding(.horizontal, 6).padding(.vertical, 5.5)
                }
                ForEach(model.profiles) { p in
                    TableRow(cells: [p.name, brightness(of: p), inputs(of: p),
                                     p.wide.map { L("layout.\($0.portrait.rawValue)") } ?? L("profiles.unchanged"),
                                     L(p.automatic ? "profiles.trigger.connect" : "profiles.trigger.manual")],
                             current: p.id == profile?.id)
                        .onTapGesture { selected = p.id; deleting = false }
                        .accessibilityAddTraits(p.id == profile?.id ? [.isButton, .isSelected] : .isButton)
                }
            }
            if let profile { content(of: profile) }
            brandText(L("profiles.note")).font(.system(size: 12)).foregroundStyle(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 13).padding(.vertical, 9)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
    }

    /// Les réglages d'un profil dans l'ordre des écrans de la page.
    private func values(of profile: Profile) -> [(screen: ImageScreen?, values: ImageValues)] {
        let screens = model.image.screens
        return (profile.image ?? [])
            .map { entry in (screens.firstIndex { $0.id == entry.id } ?? screens.count, entry) }
            .sorted { $0.0 < $1.0 }
            .map { index, entry in (index < screens.count ? screens[index] : nil, entry.values) }
    }

    private func brightness(of profile: Profile) -> String {
        let levels = values(of: profile).compactMap { $0.values.brightness.map(String.init) }
        return levels.isEmpty ? L("profiles.unchanged") : levels.joined(separator: " / ")
    }

    private func inputs(of profile: Profile) -> String {
        let names = values(of: profile).compactMap { screen, values -> String? in
            guard let input = values.input else { return nil }
            return DDCProtocol.inputNames((screen?.inputs ?? []) + [input])[input]
        }
        return names.isEmpty ? L("profiles.unchanged") : names.joined(separator: " · ")
    }

    private func content(of profile: Profile) -> some View {
        let plugged = profile.arrangement.matches(model.displays)
        let active = plugged && profile.arrangement.isApplied(to: model.displays)
        return Box(title: L("profiles.content", profile.name)) {
            Opt(title: L("profiles.layout")) {
                Switch(label: L("profiles.layout"), isOn: .constant(true)).allowsHitTesting(false)
            }
            Sep()
            Opt(title: L("profiles.modes")) {
                Switch(label: L("profiles.modes"),
                       isOn: Binding(get: { profile.modes != nil }, set: { model.setIncludesModes(profile, $0) }))
            }
            Sep()
            Opt(title: L("profiles.image")) {
                Switch(label: L("profiles.image"),
                       isOn: Binding(get: { profile.image != nil }, set: { model.setIncludesImage(profile, $0) }))
            }
            Sep()
            Opt(title: L("profiles.wide")) {
                Switch(label: L("profiles.wide"),
                       isOn: Binding(get: { profile.wide != nil }, set: { model.setIncludesWide(profile, $0) }))
            }
            Sep()
            Opt(title: L("profiles.auto")) {
                Switch(label: L("profiles.auto"), isOn: Binding(get: { profile.automatic }, set: { model.setAutomatic(profile, $0) }))
            }
            Sep()
            Opt(title: L(active ? "profiles.active" : plugged ? "profiles.ready" : "profiles.missing")) {
                HStack(spacing: 6) {
                    Button(L(deleting ? "profiles.confirmDelete" : "profiles.delete")) {
                        if deleting { model.delete(profile); deleting = false } else { deleting = true }
                    }
                    .buttonStyle(Btn())
                    Button(L("profiles.apply")) { model.apply(profile) }.buttonStyle(Btn(primary: true))
                        .opacity(!plugged || (active && profile.image == nil && profile.wide == nil && profile.modes == nil) ? 0.45 : 1)
                        .disabled(!plugged || (active && profile.image == nil && profile.wide == nil && profile.modes == nil) || model.countdown != nil)
                }
            }
        }
    }

    private var namingForm: some View {
        HStack(spacing: 8) {
            TextField(L("profiles.name"), text: $name).textFieldStyle(.plain)
                .padding(.horizontal, 9).padding(.vertical, 5).frame(width: 200)
                .background(Theme.control, in: RoundedRectangle(cornerRadius: 8))
                .onSubmit(add)
            Button(L("ok"), action: add).buttonStyle(Btn(primary: true))
        }
        .font(.system(size: 13)).padding(13)
    }

    private func add() {
        model.addProfile(named: name)
        selected = model.profiles.last?.id
        naming = false
    }
}

struct ServiceView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var updates = UpdateEngine.shared
    @State private var trusted = MenuBarInspector.trusted
    @State private var listening = MediaKeys.allowed
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("service.title"), detail: L("service.detail")) {}
            HStack(alignment: .top, spacing: M.gap) {
                service
                presence
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: M.gap) {
                Box(title: L("service.permissions"), fill: true) {
                    Opt(title: L("perm.accessibility"), small: L("perm.accessibility.use")) { Permission(trusted: trusted) }
                    Sep()
                    Opt(title: L("perm.input"), small: L("perm.input.use")) {
                        if listening { Tag(text: L("perm.granted"), color: Theme.okText) }
                        else { Button(L("perm.open")) { openInputMonitoringSettings() }.buttonStyle(Btn()) }
                    }
                }
                Box(title: L("service.updates"), note: L("about.version.short", updates.currentVersion), fill: true) {
                    Opt(title: L("upd.auto"), small: L("upd.auto.detail")) {
                        Switch(label: L("upd.auto"), isOn: $model.autoInstall)
                    }
                    Sep()
                    Opt(title: L("upd.now")) {
                        Button(L("upd.verify")) { updates.checkNow() }.buttonStyle(Btn()).disabled(updates.isBusy)
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if model.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
        }
        .onReceive(refresh) { _ in
            trusted = MenuBarInspector.trusted
            listening = MediaKeys.allowed
            model.refreshService()
        }
    }

    private var service: some View {
        Box(title: L("service.card"), fill: true, detail: {
            Tag(text: L(model.serviceOn ? "service.on" : "service.off"), color: model.serviceOn ? Theme.okText : Theme.warn)
        }) {
            Opt(title: L("service.login"), small: L("service.login.detail")) {
                Switch(label: L("service.login"), isOn: Binding(get: { model.serviceOn }, set: { model.setService($0) }))
            }
            if model.serviceNeedsApproval {
                Sep()
                Opt(title: L("service.approval")) { Button(L("perm.open")) { Service.openSettings() }.buttonStyle(Btn()) }
            }
            Sep()
            Opt(title: L("service.relaunch")) { Switch(label: L("service.relaunch"), isOn: $model.relaunchOnCrash) }
            Sep()
            Opt(title: L("service.close"), small: L("service.close.detail")) {
                Switch(label: L("service.close"), isOn: $model.closeToIcon)
            }
            Sep()
            Opt(title: L("service.suspend"), small: L("service.suspend.detail")) {
                Switch(label: L("service.suspend"), isOn: $model.suspended)
            }
        }
    }

    private var presence: some View {
        Box(title: L("service.presence"), fill: true) {
            HStack(spacing: 6) {
                ForEach(IconMode.allCases, id: \.self) { mode in
                    Button(L("icon.\(mode.rawValue)")) { model.iconMode = mode }
                        .buttonStyle(Btn(primary: model.iconMode == mode))
                        .accessibilityAddTraits(model.iconMode == mode ? .isSelected : [])
                }
            }
            brandText(L("icon.hint")).font(.system(size: 11.5)).foregroundStyle(Theme.text2)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 8)
        }
    }
}
