import mSCREENSCore
import SwiftUI

struct DispositionView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PageTitle(title: L("page.disposition"), detail: L("disposition.detail")) {
                Button(L("disposition.reset")) { model.reload() }.buttonStyle(PillButton()).disabled(!model.hasChanges)
                Button(L("disposition.apply")) { model.applyDraft() }.buttonStyle(PillButton(primary: true))
                    .disabled(!model.hasChanges || model.countdown != nil)
            }
            if let seconds = model.countdown {
                Card(title: L("confirm.title")) {
                    HStack {
                        Text(L("confirm.detail", seconds))
                        Spacer()
                        Button(L("confirm.revert")) { model.revert() }.buttonStyle(PillButton())
                        Button(L("confirm.keep")) { model.keep() }.buttonStyle(PillButton(primary: true))
                    }
                }
            }
            if model.failed { Text(L("error.generic")).foregroundStyle(Theme.warn) }
            Card(title: L("disposition.screens"), detail: L("disposition.drag")) {
                ArrangementCanvas(model: model).frame(height: 290)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 12) {
                ForEach(Array(model.draft.enumerated()), id: \.element.id) { index, display in
                    card(display, color: Theme.screenColors[index % Theme.screenColors.count])
                }
            }
            if model.draft.count > 1 {
                Card(title: L("align.title")) {
                    HStack(spacing: 6) {
                        ForEach(QuickAlignment.allCases, id: \.self) { mode in
                            Button(L("align.\(mode.rawValue)")) { model.draft = Geometry.align(model.draft, mode) }
                                .buttonStyle(PillButton())
                        }
                    }
                }
            }
        }
    }

    private func card(_ display: DisplayInfo, color: Color) -> some View {
        Card(title: "") {
            HStack {
                Circle().fill(color).frame(width: 9, height: 9)
                Text(display.name).fontWeight(.semibold)
                Spacer()
                Text(L(display.isMain ? "screen.main" : display.isPortrait ? "screen.portrait" : "screen.secondary"))
                    .font(.system(size: 11)).foregroundStyle(Theme.text2)
            }
            row(L("screen.mode"), "\(display.width) × \(display.height) · \(Int(display.refresh.rounded())) Hz · \(display.rotation)°")
            row(L("screen.position"), "x \(display.x) · y \(display.y)")
            if let density = display.pointsPerInch {
                row(L("screen.size"), L("screen.size.value", display.millimetersWide / 10, display.millimetersHigh / 10, density))
            }
            if !display.isMain {
                Button(L("screen.makeMain")) { model.draft = Geometry.setMain(model.draft, id: display.id) }
                    .buttonStyle(PillButton())
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Theme.text2)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(.system(size: 12))
    }
}

/// Les écrans à l'échelle, déplaçables à la souris ; au lâcher, l'écran se colle au bord le plus proche.
struct ArrangementCanvas: View {
    @ObservedObject var model: AppModel
    @State private var dragging: (id: String, offset: CGSize)?

    var body: some View {
        GeometryReader { proxy in
            let screens = model.draft
            let minX = screens.map(\.x).min() ?? 0, minY = screens.map(\.y).min() ?? 0
            let width = (screens.map(\.maxX).max() ?? 1) - minX, height = (screens.map(\.maxY).max() ?? 1) - minY
            // Marge autour des écrans pour pouvoir les glisser d'un côté à l'autre.
            let scale = min(proxy.size.width * 0.8 / CGFloat(max(width, 1)), proxy.size.height * 0.84 / CGFloat(max(height, 1)))
            let origin = CGPoint(x: (proxy.size.width - CGFloat(width) * scale) / 2, y: (proxy.size.height - CGFloat(height) * scale) / 2)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8).fill(Theme.bg)
                ForEach(Array(screens.enumerated()), id: \.element.id) { index, display in
                    let color = Theme.screenColors[index % Theme.screenColors.count]
                    let offset = dragging?.id == display.id ? dragging!.offset : .zero
                    tile(display, color: color)
                        .frame(width: CGFloat(display.width) * scale - 3, height: CGFloat(display.height) * scale - 3)
                        .offset(x: origin.x + CGFloat(display.x - minX) * scale + offset.width,
                                y: origin.y + CGFloat(display.y - minY) * scale + offset.height)
                        .gesture(DragGesture()
                            .onChanged { dragging = (display.id, $0.translation) }
                            .onEnded { value in
                                dragging = nil
                                model.draft = Geometry.snap(model.draft, id: display.id,
                                                            toX: display.x + Int(value.translation.width / scale),
                                                            y: display.y + Int(value.translation.height / scale))
                            })
                }
            }
        }
    }

    private func tile(_ display: DisplayInfo, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(display.name).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Theme.text)
            Text("\(display.width) × \(display.height)").font(.system(size: 11)).foregroundStyle(Theme.text2)
            if display.isMain { Text(L("screen.main")).font(.system(size: 11)).foregroundStyle(Theme.text2) }
        }
        .lineLimit(1).minimumScaleFactor(0.6).padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color.opacity(0.2), in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
