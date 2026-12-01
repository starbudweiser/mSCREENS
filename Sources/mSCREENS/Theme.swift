import AppKit
import SwiftUI

/// Interface de `maquettes/detail.html` (maquette validée) : mêmes mesures, mêmes composants. Couleurs de Socle
/// (sombre commun, clair sable). Les noms reprennent les variables et les classes de la maquette.
enum Theme {
    private static func hex(_ value: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((value >> 16) & 0xff) / 255, green: CGFloat((value >> 8) & 0xff) / 255,
                blue: CGFloat(value & 0xff) / 255, alpha: alpha)
    }

    static func dynNS(dark: NSColor, light: NSColor) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light }
    }

    private static func dyn(_ dark: UInt32, _ light: UInt32) -> Color { Color(nsColor: dynNS(dark: hex(dark), light: hex(light))) }

    // --bg, --card, --ctl, --sel, --t, --t2, --acc, --onacc, --bd, --sep, --ok, --okt, --warn, --m, --c1, --c2
    static let bgNS = dynNS(dark: hex(0x131316), light: hex(0xece3d0))
    static let cardNS = dynNS(dark: hex(0x1c1c1f), light: hex(0xf7f1e3))
    /// Barre du haut et barre latérale : surface claire du sable ; le sombre garde le fond.
    static let chromeNS = dynNS(dark: hex(0x131316), light: hex(0xf7f1e3))
    static let borderNS = dynNS(dark: hex(0x303035), light: hex(0xd6c9ab))
    static let textNS = dynNS(dark: hex(0xf5f5f7), light: hex(0x2b2619))
    static let text2NS = dynNS(dark: hex(0x98989f), light: hex(0x5c533d))
    /// Orange de l'appli, assombri sur le sable pour rester à 3:1.
    static let brandNS = dynNS(dark: hex(0xf08a52), light: hex(0xc4531e))
    /// Surface relevée de Socle : barre de titre de « À propos ».
    static let solidNS = dynNS(dark: hex(0x232327), light: hex(0xf7f1e3))

    static let bg = Color(nsColor: bgNS)
    static let card = Color(nsColor: cardNS)
    static let chrome = Color(nsColor: chromeNS)
    static let control = Color(nsColor: dynNS(dark: hex(0x2c2c31), light: hex(0xe1d6bd)))
    /// Ligne choisie : rubrique de la barre latérale, ligne courante d'un tableau.
    static let selected = Color(nsColor: dynNS(dark: hex(0x2c2c31), light: hex(0xdbcdae)))
    static let text = Color(nsColor: textNS)
    static let text2 = Color(nsColor: text2NS)
    static let accent = dyn(0x0a84ff, 0x0369a1)
    static let onAccent = Color.white
    static let border = Color(nsColor: borderNS)
    static let separator = Color(nsColor: dynNS(dark: hex(0xffffff, 0.09), light: hex(0x2b2619, 0.13)))
    /// Aplats (interrupteurs, points, passage) ; `okText` pour le texte, lisible sur le sable.
    static let ok = dyn(0x30d158, 0x34c759)
    static let okText = dyn(0x30d158, 0x276038)
    static let warn = dyn(0xff9f0a, 0x764b06)
    static let brand = Color(nsColor: brandNS)
    static let screenColors = [dyn(0xf08a52, 0xc4531e), dyn(0x7db0d1, 0x3f6f8f), dyn(0x30d158, 0x248a3d), dyn(0xbf5af2, 0x8944ab)]
}

/// Mesures de la maquette.
enum M {
    static let window = NSSize(width: 1100, height: 740)
    static let bar: CGFloat = 49
    static let side: CGFloat = 196
    static let gap: CGFloat = 12
    static let page: CGFloat = 14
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

/// `.box` et son titre `.h` (capitales, 11 pt) avec la mention de droite.
struct Box<Content: View, Detail: View>: View {
    var title: String
    var dot: Color?
    var fill = false
    @ViewBuilder var detail: Detail
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !title.isEmpty {
                HStack(spacing: 6) {
                    if let dot { Circle().fill(dot).frame(width: 9, height: 9) }
                    Text(title.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.44).lineLimit(1)
                    Spacer(minLength: 8)
                    detail.font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Theme.text2)
                .frame(height: 15)
                .padding(.bottom, 7)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.border, lineWidth: 1).allowsHitTesting(false))
    }
}

extension Box where Detail == Text {
    init(title: String, note: String = "", dot: Color? = nil, fill: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(title: title, dot: dot, fill: fill, detail: { Text(note) }, content: content)
    }
}

/// `.opt` : libellé et explication à gauche, contrôle à droite.
struct Opt<Control: View>: View {
    var title: String
    var small = ""
    @ViewBuilder var control: Control

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                brandText(title).font(.system(size: 13)).padding(.vertical, 1)
                if !small.isEmpty {
                    brandText(small).font(.system(size: 11.5)).foregroundStyle(Theme.text2).padding(.vertical, 1)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            control
        }
        .padding(.vertical, 4.5)
    }
}

/// Filet entre deux lignes (`--sep`).
struct Sep: View {
    var body: some View { Theme.separator.frame(height: 1) }
}

/// `.btn` et `.btn.pri`.
struct Btn: ButtonStyle {
    var primary = false
    /// Dans la barre du haut, le bouton hérite du texte de 12 pt.
    var size: CGFloat = 13

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, 11).padding(.vertical, 6)
            .foregroundStyle(primary ? Theme.onAccent : Theme.text)
            .background(primary ? Theme.accent : Theme.control, in: RoundedRectangle(cornerRadius: 8))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 8))
            .fixedSize()
    }
}

/// `.sw` : interrupteur 32 × 19.
struct Switch: View {
    var label: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Capsule().fill(isOn ? Theme.ok : Theme.control)
                .frame(width: 32, height: 19)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(.white).frame(width: 15, height: 15).padding(2).shadow(color: .black.opacity(0.35), radius: 1.5, y: 1)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "1" : "0")
        .accessibilityAddTraits(.isToggle)
    }
}

/// `.tag`.
struct Tag: View {
    var text: String
    var color: Color = Theme.text2

    var body: some View {
        Text(text).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Theme.control, in: Capsule())
    }
}

/// `.title` : titre de page, explication, action à droite.
struct PageTitle<Action: View>: View {
    var title: String
    var detail: String
    @ViewBuilder var action: Action

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title).font(.system(size: 19, weight: .bold))
            Text(detail).foregroundStyle(Theme.text2)
            Spacer(minLength: 0)
            action
        }
        .frame(minHeight: 26.6)
    }
}
