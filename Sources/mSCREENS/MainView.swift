import SwiftUI

struct MainView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                brandText("mSCREENS").font(.system(size: 15, weight: .bold))
                Spacer()
                Circle().fill(model.serviceOn ? Theme.ok : Theme.warn).frame(width: 8, height: 8)
                Text(L(model.serviceOn ? "state.service" : "state.manual", model.displays.count))
                    .font(.system(size: 12)).foregroundStyle(Theme.text2)
                Button(L("window.minimize")) { model.onCloseWindow?() }.buttonStyle(PillButton())
            }
            .padding(.leading, 82).padding(.trailing, 16).frame(height: 48)
            Theme.border.frame(height: 1)
            HStack(spacing: 0) {
                sidebar
                Theme.border.frame(width: 1)
                ScrollView {
                    Group {
                        switch model.page {
                        case .disposition: DispositionView(model: model)
                        case .menus: MenusView(model: model, resync: model.resync)
                        case .profiles: ProfilesView(model: model)
                        case .service: ServiceView(model: model)
                        }
                    }
                    .padding(14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(Theme.text)
        .background(Theme.bg)
        .toggleStyle(MatSwitch())
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(Page.allCases, id: \.self) { page in
                Button { model.page = page } label: {
                    HStack(spacing: 9) {
                        Image(systemName: page.symbol).frame(width: 22, height: 22)
                            .background(model.page == page ? Theme.card : Theme.control, in: RoundedRectangle(cornerRadius: 8))
                        Text(L("page.\(page.rawValue)")).fontWeight(model.page == page ? .semibold : .regular)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(model.page == page ? Theme.text : Theme.text2)
                    .padding(.horizontal, 9).padding(.vertical, 7)
                    .background(model.page == page ? Theme.control : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(12).frame(width: 196)
    }
}

struct PageTitle<Actions: View>: View {
    var title: String
    var detail: String
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title).font(.system(size: 19, weight: .bold))
            Text(detail).foregroundStyle(Theme.text2)
            Spacer()
            actions
        }
    }
}
