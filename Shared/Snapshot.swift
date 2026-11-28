import Foundation

/// Resumo do mês atual, compartilhado entre o app, o widget do iPhone, o app do Apple Watch
/// e a complicação do relógio.
struct SnapshotFinanceiro: Codable, Equatable {
    var renda: Double
    var gasto: Double
    var mesTitulo: String
    var ym: Int
    var atualizadoEm: Date

    var disponivel: Double { renda - gasto }
    /// Parte da renda já gasta, de 0 a 1.
    var fracaoGasta: Double { renda > 0 ? min(max(gasto / renda, 0), 1) : 0 }
    /// Parte da renda que ainda está livre, de 0 a 1.
    var fracaoDisponivel: Double { renda > 0 ? min(max(disponivel / renda, 0), 1) : 0 }

    static let exemplo = SnapshotFinanceiro(renda: 7500, gasto: 2758.30, mesTitulo: "Novembro de 2026",
                                            ym: 2026 * 12 + 10, atualizadoEm: Date())
}

/// Guarda o resumo numa pasta compartilhada (App Group) para o widget conseguir ler.
enum Compartilhado {
    static let grupoPadrao = "group.com.pedro.meucaixa"
    private static let chave = "snapshot.v1"

    /// O AltStore reescreve o nome do grupo ao assinar e grava o novo nome em `ALTAppGroups`.
    static var grupo: String {
        if let lista = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String],
           let primeiro = lista.first {
            return primeiro
        }
        return grupoPadrao
    }

    static var defaults: UserDefaults? { UserDefaults(suiteName: grupo) }

    static func gravar(_ s: SnapshotFinanceiro) {
        guard let d = defaults, let bytes = try? JSONEncoder().encode(s) else { return }
        d.set(bytes, forKey: chave)
    }

    static func ler() -> SnapshotFinanceiro? {
        guard let bytes = defaults?.data(forKey: chave) else { return nil }
        return try? JSONDecoder().decode(SnapshotFinanceiro.self, from: bytes)
    }
}

// MARK: - Formatação

extension Double {
    var brl: String {
        self.formatted(.currency(code: "BRL").locale(Locale(identifier: "pt_BR")))
    }
}

/// Valor curto para espaços pequenos: 842, 4,7k, 12k.
func valorCompacto(_ v: Double) -> String {
    let a = abs(v)
    let sinal = v < 0 ? "-" : ""
    if a >= 1_000_000 {
        return sinal + String(format: "%.1fM", a / 1_000_000).replacingOccurrences(of: ".", with: ",")
    }
    if a >= 10_000 {
        return sinal + String(format: "%.0fk", a / 1000)
    }
    if a >= 1000 {
        return sinal + String(format: "%.1fk", a / 1000).replacingOccurrences(of: ".", with: ",")
    }
    return sinal + String(format: "%.0f", a)
}
