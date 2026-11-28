import SwiftUI

@main
struct MeuCaixaApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}

struct RootView: View {
    @State private var mes = Mes.atual

    var body: some View {
        TabView {
            InicioView(mes: $mes)
                .tabItem { Label("Início", systemImage: "house.fill") }
            CartoesView(mes: $mes)
                .tabItem { Label("Cartões", systemImage: "creditcard.fill") }
            ParceladasView(mes: $mes)
                .tabItem { Label("Parceladas", systemImage: "square.stack.3d.up.fill") }
            AssinaturasView()
                .tabItem { Label("Assinaturas", systemImage: "arrow.triangle.2.circlepath") }
            FinanciamentosView(mes: $mes)
                .tabItem { Label("Financ.", systemImage: "building.columns.fill") }
        }
    }
}
