import ApplicationServices
import Combine
import mSCREENSCore
import SwiftUI

struct MenusView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var resync: MenuResync
    @State private var trusted = MenuBarInspector.trusted
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageTitle(title: L("page.menus"), detail: L("menus.detail")) {
                Button(L("menus.now")) { resync.run(manual: true) }.buttonStyle(PillButton(primary: true)).disabled(resync.running)
            }
            Card(title: L("menus.card")) {
                Toggle(isOn: $model.resyncEnabled) { RowLabel(title: L("menus.auto"), detail: L("menus.auto.detail")) }
                Theme.separator.frame(height: 1)
                HStack {
                    RowLabel(title: L("perm.accessibility"), detail: L("menus.permission.detail"))
                    Spacer()
                    PermissionState(trusted: trusted)
                }
            }
            Card(title: L("menus.result"), detail: resync.lastRun.map { L("menus.last", $0.formatted(date: .omitted, time: .standard)) } ?? "") {
                if !trusted {
                    Text(L("menus.result.unknown")).foregroundStyle(Theme.text2)
                } else if resync.found.isEmpty {
                    Text(L("menus.result.none")).foregroundStyle(Theme.text2)
                } else {
                    ForEach(resync.found) { icon in
                        let still = resync.remaining.contains { $0.app == icon.app }
                        HStack {
                            Text(icon.app)
                            Spacer()
                            Text(L("menus.offset", Int(abs(icon.offset)))).foregroundStyle(Theme.text2).monospacedDigit()
                            Text(L(still ? "menus.still" : "menus.fixed")).foregroundStyle(still ? Theme.warn : Theme.ok)
                        }
                    }
                }
            }
            Card(title: L("menus.tooltips")) {
                brandText(L("menus.tooltips.detail")).foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .onReceive(refresh) { _ in trusted = MenuBarInspector.trusted }
    }
}

struct PermissionState: View {
    var trusted: Bool

    var body: some View {
        if trusted {
            Text(L("perm.granted")).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.ok)
        } else {
            Button(L("perm.open")) {
                // La demande inscrit mSCREENS dans la liste, puis on ouvre le volet des réglages.
                _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(PillButton())
        }
    }
}

struct ProfilesView: View {
    @ObservedObject var model: AppModel
    @State private var name = ""
    @State private var deleting: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageTitle(title: L("page.profiles"), detail: L("profiles.detail")) {}
            Card(title: L("profiles.new")) {
                HStack {
                    TextField(L("profiles.name"), text: $name).textFieldStyle(.plain)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(Theme.control, in: RoundedRectangle(cornerRadius: 8))
                        .onSubmit(add)
                    Button(L("profiles.save"), action: add).buttonStyle(PillButton(primary: true))
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Card(title: L("profiles.list")) {
                if model.profiles.isEmpty { Text(L("profiles.empty")).foregroundStyle(Theme.text2) }
                ForEach(model.profiles) { profile in
                    row(profile)
                    if profile.id != model.profiles.last?.id { Theme.separator.frame(height: 1) }
                }
            }
            if model.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
        }
    }

    private func add() {
        model.addProfile(named: name)
        name = ""
    }

    private func row(_ profile: Profile) -> some View {
        let plugged = profile.arrangement.matches(model.displays)
        let active = plugged && profile.arrangement.isApplied(to: model.displays)
        return HStack(spacing: 10) {
            RowLabel(title: profile.name,
                     detail: L(active ? "profiles.active" : plugged ? "profiles.ready" : "profiles.missing", profile.arrangement.placements.count))
            Spacer()
            Toggle(isOn: Binding(get: { profile.automatic }, set: { model.setAutomatic(profile, $0) })) {
                Text(L("profiles.auto")).font(.system(size: 11.5)).foregroundStyle(Theme.text2)
            }
            .fixedSize()
            Button(L("profiles.apply")) { model.apply(profile) }.buttonStyle(PillButton())
                .disabled(!plugged || active || model.countdown != nil)
            Button(L(deleting == profile.id ? "profiles.confirmDelete" : "profiles.delete")) {
                if deleting == profile.id { model.delete(profile); deleting = nil } else { deleting = profile.id }
            }
            .buttonStyle(PillButton())
        }
        .padding(.vertical, 3)
    }
}

struct ServiceView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var updates = UpdateEngine.shared
    @State private var trusted = MenuBarInspector.trusted
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageTitle(title: L("page.service"), detail: L("service.detail")) {}
            Card(title: L("service.card")) {
                Toggle(isOn: Binding(get: { model.serviceOn }, set: { model.setService($0) })) {
                    RowLabel(title: L("service.login"), detail: L("service.login.detail"))
                }
                if model.serviceNeedsApproval {
                    HStack {
                        Text(L("service.approval")).foregroundStyle(Theme.warn)
                        Spacer()
                        Button(L("perm.open")) { Service.openSettings() }.buttonStyle(PillButton())
                    }
                }
                Theme.separator.frame(height: 1)
                Toggle(isOn: $model.closeToIcon) { RowLabel(title: L("service.close"), detail: L("service.close.detail")) }
            }
            Card(title: L("service.presence")) {
                Pills(values: IconMode.allCases, selection: $model.iconMode) { L("icon.\($0.rawValue)") }
                Text(L("icon.hint")).font(.system(size: 11.5)).foregroundStyle(Theme.text2)
            }
            Card(title: L("service.theme")) {
                Pills(values: AppTheme.allCases, selection: $model.theme) { L("theme.\($0.rawValue)") }
            }
            Card(title: L("service.permissions")) {
                HStack {
                    RowLabel(title: L("perm.accessibility"), detail: L("menus.permission.detail"))
                    Spacer()
                    PermissionState(trusted: trusted)
                }
            }
            Card(title: L("service.updates"), detail: L("about.version.short", updates.currentVersion)) {
                Toggle(isOn: $model.autoInstall) { RowLabel(title: L("upd.auto"), detail: L("upd.auto.detail")) }
                Button(L("upd.check")) { updates.checkNow() }.buttonStyle(PillButton()).disabled(updates.isBusy)
            }
            if model.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
        }
        .onReceive(refresh) { _ in trusted = MenuBarInspector.trusted; model.refreshService() }
    }
}

/// Panneau ouvert sous l'icône de la barre de menus.
struct PanelView: View {
    @ObservedObject var model: AppModel
    var open: (Page) -> Void
    var about: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            brandText("mSCREENS").font(.system(size: 13, weight: .bold))
            Card(title: L("page.profiles")) {
                let ready = model.profiles.filter { $0.arrangement.matches(model.displays) }
                if ready.isEmpty {
                    Button(L("panel.noProfile")) { open(.profiles) }.buttonStyle(PillButton())
                }
                ForEach(ready) { profile in
                    Button(profile.name) { model.apply(profile) }
                        .buttonStyle(PillButton(primary: profile.arrangement.isApplied(to: model.displays)))
                }
            }
            Card(title: L("menus.card")) {
                Toggle(isOn: $model.resyncEnabled) { Text(L("menus.auto")) }
                Button(L("menus.now")) { model.resync.run(manual: true) }.buttonStyle(PillButton())
            }
            Card(title: "") {
                line(L("panel.open"), "⌘O") { open(.disposition) }.keyboardShortcut("o")
                line(L("menu.settings"), "⌘,") { open(.service) }.keyboardShortcut(",")
                line(L("about.menu"), "") { about() }
                line(L("menu.quit"), "⌘Q") { NSApp.terminate(nil) }.keyboardShortcut("q")
            }
        }
        .padding(12)
        .frame(width: 320)
        .font(.system(size: 13))
        .foregroundStyle(Theme.text)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1))
        .toggleStyle(MatSwitch())
    }

    private func line(_ title: String, _ key: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Text(key).foregroundStyle(Theme.text2)
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
