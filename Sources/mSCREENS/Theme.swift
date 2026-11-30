import AppKit
import SwiftUI

/// Flat Mat : palette des maquettes validées (crème en clair, charbon en sombre), surfaces opaques, filets fins.
enum Theme {
    private static func ns(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                blue: CGFloat(hex & 0xff) / 255, alpha: 1)
    }

    static func dyn(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? ns(dark) : ns(light) }
    }

    static let bgNS = dyn(0xf4f1ec, 0x181715)
    static let textNS = dyn(0x26231e, 0xf4f1ec)
    static let text2NS = dyn(0x7b756a, 0xa19b90)

    static let bg = Color(nsColor: bgNS)
    static let card = Color(nsColor: dyn(0xffffff, 0x232220))
    static let control = Color(nsColor: dyn(0xebe6de, 0x33312d))
    static let text = Color(nsColor: textNS)
    static let text2 = Color(nsColor: text2NS)
    static let accent = Color(nsColor: dyn(0x26231e, 0xf4f1ec))
    static let onAccent = Color(nsColor: dyn(0xf4f1ec, 0x181715))
    static let brand = Color(nsColor: dyn(0xd9622b, 0xf08a52))
    static let screenColors = [Color(nsColor: dyn(0xd9622b, 0xf08a52)), Color(nsColor: dyn(0x3f6f8f, 0x7db0d1)),
                               Color(nsColor: dyn(0x3f8f5a, 0x4fae70)), Color(nsColor: dyn(0x7a5ea8, 0xb59ade))]
    static let ok = Color(nsColor: dyn(0x3f8f5a, 0x4fae70))
    static let warn = Color(nsColor: dyn(0xa76d12, 0xe0a13c))
    static let border = Color(nsColor: dyn(0xe3ddd2, 0x36332e))
    static let separator = Color(nsColor: dyn(0xeee9e0, 0x302e2a))
}

/// Texte où le « m » du nom prend la couleur de l'appli.
func brandText(_ string: String) -> Text {
    var attributed = AttributedString(string)
    var from = attributed.startIndex
    while let range = attributed[from...].range(of: "mSCREENS") {
        attributed[range.lowerBound ..< attributed.index(range.lowerBound, offsetByCharacters: 1)].foregroundColor = Theme.brand
        from = range.upperBound
    }
    return Text(attributed)
}

struct Card<Content: View>: View {
    var title: String
    var detail: String = ""
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !title.isEmpty {
                HStack {
                    Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.4)
                    Spacer()
                    Text(detail).font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Theme.text2)
            }
            content
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1))
    }
}

struct PillButton: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium))
            .padding(.horizontal, 11).padding(.vertical, 5)
            .foregroundStyle(primary ? Theme.onAccent : Theme.text)
            .background(primary ? Theme.accent : Theme.control, in: RoundedRectangle(cornerRadius: 8))
            .opacity(!enabled ? 0.4 : configuration.isPressed ? 0.7 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct MatSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                Capsule().fill(configuration.isOn ? Theme.ok : Theme.control)
                    .frame(width: 32, height: 19)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).frame(width: 15, height: 15).padding(2).shadow(radius: 1)
                    }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "1" : "0")
    }
}

/// Libellé et explication d'une ligne de réglage.
struct RowLabel: View {
    var title: String
    var detail: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            brandText(title).foregroundStyle(Theme.text)
            if !detail.isEmpty { brandText(detail).font(.system(size: 11.5)).foregroundStyle(Theme.text2) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Choix exclusif en pastilles.
struct Pills<Value: Hashable>: View {
    var values: [Value]
    @Binding var selection: Value
    var label: (Value) -> String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(values, id: \.self) { value in
                Button(label(value)) { selection = value }
                    .buttonStyle(PillButton(primary: value == selection))
                    .accessibilityAddTraits(value == selection ? .isSelected : [])
            }
        }
    }
}
