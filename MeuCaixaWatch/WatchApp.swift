import SwiftUI
import WatchConnectivity
import WidgetKit

@main
struct MeuCaixaWatchApp: App {
    @StateObject private var receptor = ReceptorWatch()

    var body: some Scene {
        WindowGroup {
            TelaWatch()
                .environmentObject(receptor)
        }
    }
}

/// Recebe o resumo do iPhone, guarda para a complicação e atualiza o mostrador.
final class ReceptorWatch: NSObject, ObservableObject, WCSessionDelegate {
    @Published var snapshot: SnapshotFinanceiro? = Compartilhado.ler()

    override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    private func aplicar(_ contexto: [String: Any]) {
        guard let bytes = contexto["snapshot"] as? Data,
              let s = try? JSONDecoder().decode(SnapshotFinanceiro.self, from: bytes) else { return }
        Compartilhado.gravar(s)
        DispatchQueue.main.async { self.snapshot = s }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func session(_ session: WCSession,
                 activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        aplicar(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        aplicar(applicationContext)
    }
}

struct TelaWatch: View {
    @EnvironmentObject var receptor: ReceptorWatch

    var body: some View {
        ScrollView {
            if let s = receptor.snapshot {
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        Medidor(progresso: s.fracaoGasta, cor: s.corMedidor, espessura: 10)
                        Limao(cor: Secao.inicio.cor, tamanho: 40)
                            .padding(.bottom, 2)
                    }
                    .padding(.horizontal, 8)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Medidor da renda gasta")
                    .accessibilityValue("\(Int((s.fracaoGasta * 100).rounded())) por cento")

                    Text(s.disponivel >= 0 ? "Disponível" : "Acima da renda")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(s.disponivel.brl)
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("Gasto \(s.gasto.brl) de \(s.renda.brl)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text(s.mesTitulo)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            } else {
                VStack(spacing: 8) {
                    Limao(cor: Secao.inicio.cor, tamanho: 44)
                    Text("Abra o Meu Caixa no iPhone para sincronizar.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
    }
}
