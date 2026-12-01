import SwiftUI

/// Charpente de la maquette : barre du haut de 49 pt (boutons de la fenêtre, nom, état, réduction), barre latérale de
/// 196 pt, page.
struct MainView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            bar.frame(height: M.bar - 1).background(Theme.chrome)
            Theme.border.frame(height: 1)
            HStack(spacing: 0) {
                sidebar.frame(width: M.side - 1).background(Theme.chrome, ignoresSafeAreaEdges: [])
                Theme.border.frame(width: 1)
                // La page occupe au moins la hauteur disponible : la disposition y étire son dessin.
                GeometryReader { proxy in
                    ScrollView {
                        page.padding(M.page).frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .topLeading)
                    }
                }
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(Theme.text)
        .background(Theme.bg)
        .ignoresSafeArea()
    }

    private var bar: some View {
        HStack(spacing: 8) {
            // La place des boutons de la fenêtre, posés par la fenêtre sur le même axe.
            brandText("mSCREENS").font(.system(size: 15, weight: .bold)).padding(.leading, 86)
            Spacer()
            Circle().fill(model.serviceOn ? Theme.ok : Theme.warn).frame(width: 8, height: 8)
            Text(L(model.serviceOn ? "state.service" : "state.manual", model.displays.count))
                .font(.system(size: 12)).foregroundStyle(Theme.text2)
            Button(L("window.minimize")) { model.onCloseWindow?() }.buttonStyle(Btn(size: 12))
        }
        .padding(.trailing, 16)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(Page.allCases, id: \.self) { page in
                let on = model.page == page
                Button { model.show(page) } label: {
                    HStack(spacing: 9) {
                        Text(page.glyph).font(.system(size: 12)).foregroundStyle(Theme.text)
                            .frame(width: 22, height: 22)
                            .background(on ? Theme.card : Theme.control, in: RoundedRectangle(cornerRadius: 8))
                        Text(L("page.\(page.rawValue)")).fontWeight(on ? .semibold : .regular)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(on ? Theme.text : Theme.text2)
                    .padding(.horizontal, 9).padding(.vertical, 7)
                    .background(on ? Theme.selected : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            Spacer()
            HStack(spacing: 6) {
                Circle().fill(model.activeProfile == nil ? Theme.text2 : Theme.ok).frame(width: 8, height: 8)
                Text(model.activeProfile.map { L("profile.current", $0.name) } ?? L("profile.none"))
                    .font(.system(size: 11.5)).foregroundStyle(Theme.text2).lineLimit(1)
            }
            .padding(6)
        }
        .padding(12)
    }

    @ViewBuilder private var page: some View {
        switch model.page {
        case .disposition: DispositionView(model: model)
        case .image: ImageView(model: model, image: model.image)
        case .resolutions: ResolutionView(model: model, modes: model.modes)
        case .wide: WideView(model: model, wide: model.wide)
        case .menus: MenusView(model: model, resync: model.resync, bar: model.bar)
        case .profiles: ProfilesView(model: model)
        case .service: ServiceView(model: model)
        }
    }
}
