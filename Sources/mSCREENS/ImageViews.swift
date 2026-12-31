import Combine
import mSCREENSCore
import SwiftUI

/// `.sl` : libellé, curseur (piste de 6 pt, poignée de 14 pt), valeur.
struct SliderRow: View {
    var title: String
    /// nil : réglage indisponible.
    var value: Int?
    var labelWidth: CGFloat = 110
    var valueWidth: CGFloat = 54
    var padding: CGFloat = 5
    /// Valeur affichée quand ce n'est pas un pourcentage.
    var text: String?
    var set: (Int) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title).foregroundStyle(Theme.text2).lineLimit(1).minimumScaleFactor(0.8)
                .frame(width: labelWidth, alignment: .leading)
            Track(value: value) { set($0) }
                .allowsHitTesting(value != nil)
            Text(text ?? value.map { L("percent", $0) } ?? "—").fontWeight(.bold).monospacedDigit().lineLimit(1)
                // « 100 % » déborde dans l'écart plutôt que d'être coupé, comme dans la maquette.
                .fixedSize().frame(width: valueWidth, alignment: .trailing)
        }
        .frame(height: 18)
        .padding(.vertical, padding)
        .opacity(value == nil ? 0.45 : 1)
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue(text ?? value.map { L("percent", $0) } ?? "")
        .accessibilityAdjustableAction { direction in
            guard let value else { return }
            set(Percent.clamp(value + (direction == .increment ? 5 : -5)))
        }
    }
}

/// La piste seule, aussi utilisée par l'indicateur.
struct Track: View {
    var value: Int?
    var set: (Int) -> Void = { _ in }

    var body: some View {
        GeometryReader { proxy in
            let x = proxy.size.width * CGFloat(value ?? 0) / 100
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.control).frame(height: 6)
                Capsule().fill(Theme.accent).frame(width: x, height: 6)
                Circle().fill(.white).frame(width: 14, height: 14).shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                    .offset(x: x - 7)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                set(Percent.clamp(Int((drag.location.x / max(proxy.size.width, 1) * 100).rounded())))
            })
        }
        .frame(height: 18)
    }
}

/// Page « Image et son ».
struct ImageView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var image: ImageController
    @State private var editing: Schedule.Kind?
    @State private var trusted = MenuBarInspector.trusted
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.image"), detail: L("image.detail")) {}
            if let seconds = image.inputCountdown {
                Box(title: "") {
                    Opt(title: L("image.input.confirm"), small: L("image.input.confirm.detail", seconds)) {
                        Button(L("confirm.revert")) { image.revertInput() }.buttonStyle(Btn())
                        Button(L("confirm.keep")) { image.keepInput() }.buttonStyle(Btn(primary: true))
                    }
                }
            }
            screens
            synchronisation
            scheduleBox
        }
        .onReceive(refresh) { _ in
            trusted = MenuBarInspector.trusted
            // L'autorisation vient d'être accordée : l'interception démarre sans relancer.
            if image.keys { image.onKeys?() }
        }
    }

    private var screens: some View {
        let items = Array(image.screens.enumerated())
        let rows = stride(from: 0, to: items.count, by: 2).map { Array(items[$0 ..< min($0 + 2, items.count)]) }
        return VStack(spacing: M.gap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: M.gap) {
                    ForEach(row, id: \.element.id) { index, screen in
                        card(screen, color: Theme.screenColors[index % Theme.screenColors.count])
                    }
                    if row.count == 1 { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func card(_ screen: ImageScreen, color: Color) -> some View {
        Box(title: screen.name, dot: color, fill: true, detail: {
            Tag(text: L(screen.link == .ddc ? "image.ddc.ok" : screen.link == .checking ? "image.ddc.checking" : "image.ddc.missing"),
                color: screen.link == .ddc ? Theme.okText : screen.link == .checking ? Theme.text2 : Theme.warn)
        }) {
            ForEach(ImageSetting.allCases, id: \.self) { setting in
                SliderRow(title: L("image.\(setting.rawValue)"), value: screen.value(setting)) {
                    image.set(setting, of: screen.id, to: $0)
                }
            }
            Text(L("image.input").uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44)
                .foregroundStyle(Theme.text2).frame(height: 15).padding(.top, 8).padding(.bottom, 7)
            inputs(screen)
        }
    }

    @ViewBuilder private func inputs(_ screen: ImageScreen) -> some View {
        HStack(spacing: 6) {
            if screen.link == .ddc && !screen.inputs.isEmpty {
                let names = DDCProtocol.inputNames(screen.inputs)
                ForEach(screen.inputs, id: \.self) { value in
                    Button(names[value] ?? "\(value)") { image.switchInput(of: screen.id, to: value) }
                        .buttonStyle(Btn(primary: screen.values.input == value))
                        .disabled(image.inputCountdown != nil)
                        .accessibilityAddTraits(screen.values.input == value ? .isSelected : [])
                }
            } else {
                ForEach(["DisplayPort", "HDMI"], id: \.self) { name in
                    Button(name) {}.buttonStyle(Btn()).disabled(true).opacity(0.45)
                }
            }
        }
    }

    private var synchronisation: some View {
        let link = L(image.screens.count == 2 ? "image.link.two" : "image.link")
        let offsets = image.shownOffsets.map { L("image.offset", $0) }.joined(separator: ", ")
        return Box(title: L("image.sync")) {
            Opt(title: link,
                small: offsets.isEmpty ? "" : L(image.linked ? "image.link.kept" : "image.link.current", offsets)) {
                Switch(label: link, isOn: $image.linked)
            }
            Sep()
            Opt(title: L("image.keys"),
                small: L(image.keys && !trusted ? "image.keys.permission" : "image.keys.detail")) {
                if image.keys && !trusted { Button(L("perm.open")) { SystemAccess.request(opensPane: true) }.buttonStyle(Btn()) }
                Switch(label: L("image.keys"), isOn: $image.keys)
            }
            Sep()
            Opt(title: L("image.indicator")) { Switch(label: L("image.indicator"), isOn: $image.indicator) }
        }
    }

    private var scheduleBox: some View {
        Box(title: L("image.schedules")) {
            ForEach($image.schedules) { $schedule in
                if schedule.kind != image.schedules.first?.kind { Sep() }
                let name = L("image.schedule.\(schedule.kind.rawValue)")
                HStack(spacing: 12) {
                    // Un clic sur la ligne ouvre l'heure et les valeurs.
                    Button { editing = schedule.kind } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(L("image.schedule.title", time(schedule), name)).font(.system(size: 13)).padding(.vertical, 1)
                            Text(L("image.schedule.detail", schedule.brightness, schedule.warmth))
                                .font(.system(size: 11.5)).foregroundStyle(Theme.text2).padding(.vertical, 1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: Binding(get: { editing == schedule.kind }, set: { if !$0 { editing = nil } }),
                             arrowEdge: .bottom) { ScheduleEditor(schedule: $schedule) }
                    Switch(label: name, isOn: $schedule.enabled)
                }
                .padding(.vertical, 4.5)
            }
        }
    }

    private func time(_ schedule: Schedule) -> String { L("time.format", schedule.hour, schedule.minute) }
}

private struct ScheduleEditor: View {
    @Binding var schedule: Schedule

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L("image.schedule.time")).foregroundStyle(Theme.text2)
                Spacer()
                DatePicker(L("image.schedule.time"), selection: Binding(
                    get: { Calendar.current.date(from: DateComponents(hour: schedule.hour, minute: schedule.minute)) ?? Date() },
                    set: { date in
                        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                        schedule.hour = parts.hour ?? 0; schedule.minute = parts.minute ?? 0
                    }), displayedComponents: .hourAndMinute)
                    .labelsHidden()
            }
            .padding(.vertical, 5)
            SliderRow(title: L("image.brightness"), value: schedule.brightness, labelWidth: 80, valueWidth: 44) {
                schedule.brightness = $0
            }
            SliderRow(title: L("image.warmth"), value: schedule.warmth, labelWidth: 80, valueWidth: 44) { schedule.warmth = $0 }
        }
        .font(.system(size: 13)).padding(13).frame(width: 300)
    }
}
