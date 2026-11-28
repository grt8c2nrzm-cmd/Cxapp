import SwiftUI

@main
struct MeuCaixaApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var fase

    init() {
        ConectividadeWatch.shared.iniciar()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
        .onChange(of: fase) { _, nova in
            // Atualiza o widget e o relógio ao abrir o app (por exemplo, na virada do mês).
            if nova == .active { store.publicarSnapshot() }
        }
    }
}

struct RootView: View {
    @State private var mes = Mes.atual

    var body: some View {
        TabView {
            Tab("Início", systemImage: "house.fill") {
                InicioView(mes: $mes)
            }
            Tab("Cartões", systemImage: "creditcard.fill") {
                CartoesView(mes: $mes)
            }
            Tab("Parceladas", systemImage: "square.stack.3d.up.fill") {
                ParceladasView(mes: $mes)
            }
            Tab("Assinaturas", systemImage: "arrow.triangle.2.circlepath") {
                AssinaturasView()
            }
            Tab("Financ.", systemImage: "building.columns.fill") {
                FinanciamentosView(mes: $mes)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
