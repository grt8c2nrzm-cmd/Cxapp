import Foundation
import SwiftUI

// MARK: - Calendário e mês

extension Calendar {
    static let app: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "pt_BR")
        return c
    }()
}

extension Date {
    var partes: (ano: Int, mes: Int, dia: Int) {
        let c = Calendar.app.dateComponents([.year, .month, .day], from: self)
        return (c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }
}

/// Monta uma data ajustando o dia ao último dia do mês quando ele não existe (ex.: 31 em abril).
func dataValida(_ ano: Int, _ mes: Int, _ dia: Int) -> Date {
    let base = Calendar.app.date(from: DateComponents(year: ano, month: mes, day: 1)) ?? Date()
    let ultimo = Calendar.app.range(of: .day, in: .month, for: base)?.count ?? 28
    return Calendar.app.date(from: DateComponents(year: ano, month: mes, day: min(dia, ultimo))) ?? base
}

struct Mes: Hashable, Comparable, Identifiable {
    var ym: Int
    var id: Int { ym }

    init(ym: Int) { self.ym = ym }
    init(ano: Int, mes: Int) { self.ym = ano * 12 + (mes - 1) }
    init(data: Date) {
        let p = data.partes
        self.ym = p.ano * 12 + (p.mes - 1)
    }

    static var atual: Mes { Mes(data: Date()) }
    static let nomes = ["janeiro", "fevereiro", "março", "abril", "maio", "junho",
                        "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"]

    var ano: Int { ym / 12 }
    var numero: Int { ym % 12 + 1 }
    var nome: String { Mes.nomes[ym % 12] }
    var titulo: String { nome.prefix(1).uppercased() + String(nome.dropFirst()) + " de \(ano)" }
    var curto: String { String(nome.prefix(3)).capitalized }
    var curtoComAno: String { "\(curto)/\(String(ano).suffix(2))" }

    func somando(_ n: Int) -> Mes { Mes(ym: ym + n) }
    static func < (a: Mes, b: Mes) -> Bool { a.ym < b.ym }
}

// MARK: - Entidades

struct Cartao: Identifiable, Codable, Hashable {
    var id = UUID()
    var nome: String
    var limite: Double
    var fechamento: Int
    var vencimento: Int
    var corIndex: Int
}

struct Gasto: Identifiable, Codable, Hashable {
    var id = UUID()
    /// nil = gasto sem cartão (Pix, débito, dinheiro, boleto)
    var cartaoID: UUID?
    var data: Date
    var descricao: String
    var categoria: String
    var valor: Double
    var forma: String = "cartao"
}

struct Parcelada: Identifiable, Codable, Hashable {
    var id = UUID()
    var cartaoID: UUID
    var descricao: String
    var total: Double
    var parcelas: Int
    var data: Date

    var valorParcela: Double { total / Double(max(parcelas, 1)) }
}

struct Assinatura: Identifiable, Codable, Hashable {
    var id = UUID()
    var nome: String
    var valor: Double
    var anual: Bool
    var dia: Int
    var mes: Int
    var cartaoID: UUID?
    var ativa: Bool

    var valorMensal: Double { anual ? valor / 12 : valor }
}

struct Financiamento: Identifiable, Codable, Hashable {
    var id = UUID()
    var nome: String
    var valorFinanciado: Double?
    var juros: Double?
    var parcela: Double
    var parcelas: Int
    var pagas: Int
    var primeira: Date

    var restantes: Int { max(0, parcelas - min(pagas, parcelas)) }
}

struct Dados: Codable {
    var renda: Double = 0
    var exemplo: Bool = false
    var cartoes: [Cartao] = []
    var gastos: [Gasto] = []
    var parceladas: [Parcelada] = []
    var assinaturas: [Assinatura] = []
    var financiamentos: [Financiamento] = []
}

// MARK: - Resultados calculados

struct ItemFatura: Identifiable {
    enum Tipo { case gasto, parcela, assinatura }
    let id = UUID()
    let tipo: Tipo
    let data: Date
    let titulo: String
    let detalhe: String
    let valor: Double
    let refID: UUID
    let cartao: Cartao?
}

struct Fatura: Identifiable {
    let cartao: Cartao
    let itens: [ItemFatura]
    var id: UUID { cartao.id }
    var total: Double { itens.reduce(0) { $0 + $1.valor } }
}

struct ParcelaFin: Identifiable {
    let fin: Financiamento
    let k: Int
    var id: UUID { fin.id }
}

struct ResumoMes {
    var faturas: [Fatura]
    var assinaturasAvulsas: [Assinatura]
    var financiamentos: [ParcelaFin]
    var semCartao: [Gasto]

    var totalSemCartao: Double { semCartao.reduce(0) { $0 + $1.valor } }
    var totalFaturas: Double { faturas.reduce(0) { $0 + $1.total } }
    var totalAssinaturas: Double { assinaturasAvulsas.reduce(0) { $0 + $1.valor } }
    var totalFinanciamentos: Double { financiamentos.reduce(0) { $0 + $1.fin.parcela } }
    var total: Double { totalFaturas + totalAssinaturas + totalFinanciamentos + totalSemCartao }
}

struct Vencimento: Identifiable {
    let id = UUID()
    let dia: Int
    let titulo: String
    let valor: Double
}

struct CategoriaTotal: Identifiable {
    let categoria: String
    let total: Double
    var id: String { categoria }
}

struct PontoMes: Identifiable {
    let mes: Mes
    let total: Double
    var id: Int { mes.ym }
}

// MARK: - Apresentação

let coresCartao: [Color] = [.teal, .blue, .purple, .pink, .orange, .gray]
let nomesCores = ["Verde-azulado", "Azul", "Roxo", "Rosa", "Laranja", "Cinza"]
struct FormaPagamento: Identifiable {
    let id: String
    let nome: String
}

let formasSemCartao = [
    FormaPagamento(id: "pix", nome: "Pix"),
    FormaPagamento(id: "debito", nome: "Débito"),
    FormaPagamento(id: "dinheiro", nome: "Dinheiro"),
    FormaPagamento(id: "boleto", nome: "Boleto")
]

func nomeForma(_ id: String) -> String {
    formasSemCartao.first { $0.id == id }?.nome ?? "Cartão"
}

let categorias = ["Mercado", "Restaurante", "Transporte", "Saúde", "Casa", "Lazer", "Compras", "Educação", "Outros"]

extension Cartao {
    var cor: Color { coresCartao[abs(corIndex) % coresCartao.count] }
}

extension Double {
    var brl: String {
        self.formatted(.currency(code: "BRL").locale(Locale(identifier: "pt_BR")))
    }
}

func parseValor(_ s: String) -> Double? {
    var t = s.trimmingCharacters(in: .whitespaces)
    if t.isEmpty { return nil }
    if t.contains(",") {
        t = t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
    }
    return Double(t)
}

func textoValor(_ v: Double?) -> String {
    guard let v = v else { return "" }
    return String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",")
}

func diaMes(_ d: Date) -> String {
    let p = d.partes
    return String(format: "%02d/%02d", p.dia, p.mes)
}
