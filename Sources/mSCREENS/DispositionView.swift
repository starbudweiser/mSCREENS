import mSCREENSCore
import SwiftUI

struct DispositionView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: M.gap) {
            PageTitle(title: L("page.disposition"), detail: L("disposition.detail")) {
                Button(L("disposition.apply")) { model.applyDraft() }.buttonStyle(Btn(primary: true))
            }
            if let seconds = model.countdown {
                Box(title: "") {
                    Opt(title: L("confirm.title"), small: L("confirm.detail", seconds)) {
                        Button(L("confirm.revert")) { model.revert() }.buttonStyle(Btn())
                        Button(L("confirm.keep")) { model.keep() }.buttonStyle(Btn(primary: true))
                    }
                }
            }
            Box(title: L("disposition.screens"), note: L("disposition.drag")) {
                ArrangementCanvas(model: model).frame(height: 300)
                if model.failed { Text(L("error.generic")).font(.system(size: 12)).foregroundStyle(Theme.warn).padding(.top, 6) }
            }
            cards
            if model.draft.count > 1 {
                Box(title: L("align.title")) {
                    HStack(spacing: 6) {
                        ForEach(Array(QuickAlignment.allCases.enumerated()), id: \.element) { index, mode in
                            Button(L("align.\(mode.rawValue)")) { model.draft = Geometry.align(model.draft, mode) }
                                .buttonStyle(Btn(primary: index == 0))
                        }
                    }
                }
            }
        }
    }

    private var cards: some View {
        let items = Array(model.draft.enumerated())
        let rows = stride(from: 0, to: items.count, by: 2).map { Array(items[$0 ..< min($0 + 2, items.count)]) }
        return VStack(spacing: M.gap) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: M.gap) {
                    ForEach(row, id: \.element.id) { index, display in
                        ScreenCard(model: model, display: display, color: Theme.screenColors[index % Theme.screenColors.count])
                    }
                    if row.count == 1 { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
            }
        }
    }
}

/// Place d'un écran par rapport à l'écran principal.
func placeLabel(_ display: DisplayInfo, among displays: [DisplayInfo]) -> String {
    guard !display.isMain, let main = displays.first(where: \.isMain) else { return L("screen.main.note") }
    if display.x >= main.maxX { return L("screen.right") }
    if display.maxX <= main.x { return L("screen.left") }
    return L(display.y < main.y ? "screen.above" : "screen.below")
}

private struct ScreenCard: View {
    @ObservedObject var model: AppModel
    var display: DisplayInfo
    var color: Color
    @State private var editingPosition = false
    @State private var calibrating = false

    var body: some View {
        Box(title: display.name, note: placeLabel(display, among: model.draft), dot: color) {
            Opt(title: L("screen.position"), small: "x \(display.x) · y \(display.y)") {
                Button(L("screen.edit")) { editingPosition = true }.buttonStyle(Btn())
                    .popover(isPresented: $editingPosition, arrowEdge: .bottom) {
                        PositionEditor(model: model, display: display) { editingPosition = false }
                    }
            }
            Sep()
            Opt(title: L("screen.size"), small: display.pointsPerInch.map {
                L("screen.size.value", display.millimetersWide / 10, display.millimetersHigh / 10, $0)
            } ?? "—") {
                Button(L("screen.calibrate")) { calibrating = true }.buttonStyle(Btn())
                    .popover(isPresented: $calibrating, arrowEdge: .bottom) {
                        Calibration(model: model, display: display) { calibrating = false }
                    }
            }
        }
    }
}

private struct NumberField: View {
    var title: String
    @Binding var text: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, text: $text).textFieldStyle(.plain).multilineTextAlignment(.trailing).monospacedDigit()
                .padding(.horizontal, 9).padding(.vertical, 5).frame(width: 90)
                .background(Theme.control, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct PositionEditor: View {
    @ObservedObject var model: AppModel
    var display: DisplayInfo
    var close: () -> Void
    @State private var x = ""
    @State private var y = ""

    var body: some View {
        VStack(spacing: 8) {
            if display.isMain {
                Text(L("screen.main.fixed")).foregroundStyle(Theme.text2).fixedSize(horizontal: false, vertical: true)
            } else {
                NumberField(title: "x", text: $x)
                NumberField(title: "y", text: $y)
                HStack {
                    Button(L("screen.makeMain")) { model.draft = Geometry.setMain(model.draft, id: display.id); close() }
                        .buttonStyle(Btn())
                    Spacer()
                    Button(L("ok")) {
                        if let newX = Int(x), let newY = Int(y) {
                            model.draft = Geometry.snap(model.draft, id: display.id, toX: newX, y: newY, magnet: 0)
                        }
                        close()
                    }
                    .buttonStyle(Btn(primary: true))
                }
            }
        }
        .font(.system(size: 13)).padding(13).frame(width: 300)
        .onAppear { x = "\(display.x)"; y = "\(display.y)" }
    }
}

/// Taille réelle mesurée à la règle, quand l'écran annonce une valeur fausse.
private struct Calibration: View {
    @ObservedObject var model: AppModel
    var display: DisplayInfo
    var close: () -> Void
    @State private var width = ""
    @State private var height = ""

    var body: some View {
        VStack(spacing: 8) {
            Text(L("calibrate.help")).foregroundStyle(Theme.text2).font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
            NumberField(title: L("calibrate.width"), text: $width)
            NumberField(title: L("calibrate.height"), text: $height)
            HStack {
                Button(L("calibrate.reset")) { model.calibrate(display.id, nil); close() }.buttonStyle(Btn())
                Spacer()
                Button(L("ok")) {
                    if let w = number(width), let h = number(height), w > 5, h > 5 {
                        model.calibrate(display.id, CGSize(width: w * 10, height: h * 10))
                    }
                    close()
                }
                .buttonStyle(Btn(primary: true))
            }
        }
        .font(.system(size: 13)).padding(13).frame(width: 300)
        .onAppear {
            width = String(format: "%.1f", locale: .current, display.millimetersWide / 10)
            height = String(format: "%.1f", locale: .current, display.millimetersHigh / 10)
        }
    }

    private func number(_ text: String) -> Double? { Double(text.replacingOccurrences(of: ",", with: ".")) }
}

/// Les écrans à l'échelle, 8 pt entre voisins et la zone de passage du curseur en vert ; ils se déplacent à la souris.
struct ArrangementCanvas: View {
    @ObservedObject var model: AppModel
    @State private var dragging: (id: String, offset: CGSize)?

    var body: some View {
        GeometryReader { proxy in
            let screens = model.draft
            let minX = screens.map(\.x).min() ?? 0, minY = screens.map(\.y).min() ?? 0
            let width = (screens.map(\.maxX).max() ?? 1) - minX, height = (screens.map(\.maxY).max() ?? 1) - minY
            let scale = min(proxy.size.width * 0.667 / CGFloat(max(width, 1)), proxy.size.height * 0.8 / CGFloat(max(height, 1)))
            let origin = CGPoint(x: (proxy.size.width - CGFloat(width) * scale) / 2, y: (proxy.size.height - CGFloat(height) * scale) / 2)
            let rect: (DisplayInfo) -> CGRect = { d in
                CGRect(x: origin.x + CGFloat(d.x - minX) * scale, y: origin.y + CGFloat(d.y - minY) * scale,
                       width: CGFloat(d.width) * scale, height: CGFloat(d.height) * scale)
            }
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8).fill(Theme.bg)
                ForEach(Array(screens.enumerated()), id: \.element.id) { index, display in
                    let color = Theme.screenColors[index % Theme.screenColors.count]
                    let offset = dragging?.id == display.id ? dragging!.offset : .zero
                    let frame = rect(display).insetBy(dx: 4, dy: 0)
                    tile(display, color: color)
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX + offset.width, y: frame.minY + offset.height)
                        .gesture(DragGesture()
                            .onChanged { dragging = (display.id, $0.translation) }
                            .onEnded { value in
                                dragging = nil
                                model.draft = Geometry.snap(model.draft, id: display.id,
                                                            toX: display.x + Int(value.translation.width / scale),
                                                            y: display.y + Int(value.translation.height / scale))
                            })
                }
                if dragging == nil {
                    ForEach(passages(screens), id: \.self) { passage in
                        let x = origin.x + CGFloat(passage.x - minX) * scale
                        let top = origin.y + CGFloat(passage.top - minY) * scale
                        Capsule().fill(Theme.ok).frame(width: 6, height: CGFloat(passage.bottom - passage.top) * scale)
                            .offset(x: x - 3, y: top)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
    }

    private struct Passage: Hashable { var x, top, bottom: Int }

    /// Bords verticaux communs à deux écrans : là où le curseur passe de l'un à l'autre.
    private func passages(_ screens: [DisplayInfo]) -> [Passage] {
        screens.flatMap { a in
            screens.compactMap { b -> Passage? in
                let top = max(a.y, b.y), bottom = min(a.maxY, b.maxY)
                return a.maxX == b.x && bottom > top ? Passage(x: a.maxX, top: top, bottom: bottom) : nil
            }
        }
    }

    private func tile(_ display: DisplayInfo, color: Color) -> some View {
        let inches = (display.millimetersWide * display.millimetersWide + display.millimetersHigh * display.millimetersHigh).squareRoot() / 25.4
        return VStack(spacing: 1) {
            Text(display.name).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.text)
            if display.isMain {
                Text("\(Int(inches))\" · \(display.width) × \(display.height) · \(Int(display.refresh.rounded())) Hz")
                Text(L("screen.main"))
            } else {
                Text("\(display.width) × \(display.height)")
                Text("\(Int(display.refresh.rounded())) Hz · \(display.rotation)°")
            }
        }
        .font(.system(size: 11.5)).foregroundStyle(Theme.text2)
        .lineLimit(1).minimumScaleFactor(0.6).padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
