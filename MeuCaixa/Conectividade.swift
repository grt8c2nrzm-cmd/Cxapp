import Foundation
import WatchConnectivity

/// Envia o resumo do mês para o Apple Watch.
final class ConectividadeWatch: NSObject, WCSessionDelegate {
    static let shared = ConectividadeWatch()

    func iniciar() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func enviar(_ s: SnapshotFinanceiro) {
        guard WCSession.isSupported() else { return }
        let sessao = WCSession.default
        guard sessao.activationState == .activated, sessao.isWatchAppInstalled else { return }
        guard let bytes = try? JSONEncoder().encode(s) else { return }
        try? sessao.updateApplicationContext(["snapshot": bytes])
    }

    func session(_ session: WCSession,
                 activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {}

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
