import Foundation
import SwiftUI
import WidgetKit

/// Guarda todos os dados em um arquivo JSON na pasta Documentos do app
/// (visível no app Arquivos > No meu iPhone > Meu Caixa).
final class Store: ObservableObject {
    @Published var dados: Dados {
        didSet { gravar() }
    }
    let arquivo: URL

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("MeuCaixa.json")
        self.arquivo = url
        if let bytes = try? Data(contentsOf: url),
           let lido = try? Store.decoder.decode(Dados.self, from: bytes) {
            self.dados = lido
        } else {
            self.dados = Store.exemplo()
        }
        gravar()
    }

    private func gravar() {
        do {
            let bytes = try Store.encoder.encode(dados)
            try bytes.write(to: arquivo, options: .atomic)
        } catch {
            print("Erro ao salvar: \(error)")
        }
        publicarSnapshot()
    }

    /// Grava o resumo do mês atual para o widget e envia ao Apple Watch.
    func publicarSnapshot() {
        let m = Mes.atual
        let s = SnapshotFinanceiro(renda: dados.renda, gasto: resumo(m).total,
                                   mesTitulo: m.titulo, ym: m.ym, atualizadoEm: Date())
        Compartilhado.gravar(s)
        WidgetCenter.shared.reloadAllTimelines()
        ConectividadeWatch.shared.enviar(s)
    }

    // MARK: Backup

    func limpar() { dados = Dados() }

    func importar(_ bytes: Data) -> Bool {
        guard let novo = try? Store.decoder.decode(Dados.self, from: bytes) else { return false }
        dados = novo
        return true
    }

    // MARK: Edição genérica

    func upsert<T: Identifiable>(_ item: T, in caminho: WritableKeyPath<Dados, [T]>) where T.ID == UUID {
        if let i = dados[keyPath: caminho].firstIndex(where: { $0.id == item.id }) {
            dados[keyPath: caminho][i] = item
        } else {
            dados[keyPath: caminho].append(item)
        }
    }

    func remover<T: Identifiable>(_ item: T, de caminho: WritableKeyPath<Dados, [T]>) where T.ID == UUID {
        dados[keyPath: caminho].removeAll { $0.id == item.id }
    }

    func removerCartao(_ c: Cartao) {
        dados.gastos.removeAll { $0.cartaoID == c.id }
        dados.parceladas.removeAll { $0.cartaoID == c.id }
        for i in dados.assinaturas.indices where dados.assinaturas[i].cartaoID == c.id {
            dados.assinaturas[i].cartaoID = nil
        }
        dados.cartoes.removeAll { $0.id == c.id }
    }

    func alternar(_ a: Assinatura) {
        guard let i = dados.assinaturas.firstIndex(where: { $0.id == a.id }) else { return }
        dados.assinaturas[i].ativa.toggle()
    }

    func pagar(_ f: Financiamento) {
        guard let i = dados.financiamentos.firstIndex(where: { $0.id == f.id }) else { return }
        if dados.financiamentos[i].pagas < dados.financiamentos[i].parcelas {
            dados.financiamentos[i].pagas += 1
        }
    }

    func desfazerPagamento(_ f: Financiamento) {
        guard let i = dados.financiamentos.firstIndex(where: { $0.id == f.id }) else { return }
        if dados.financiamentos[i].pagas > 0 {
            dados.financiamentos[i].pagas -= 1
        }
    }

    // MARK: Cálculos

    func cartao(_ id: UUID?) -> Cartao? {
        guard let id = id else { return nil }
        return dados.cartoes.first { $0.id == id }
    }

    /// Mês de vencimento da fatura onde cai uma cobrança feita no mês `m`, no dia `dia`.
    func mesFatura(_ m: Mes, dia: Int, _ c: Cartao) -> Mes {
        var x = m
        if dia > c.fechamento { x = x.somando(1) }
        return c.vencimento > c.fechamento ? x : x.somando(1)
    }

    func mesFatura(data: Date, _ c: Cartao) -> Mes {
        mesFatura(Mes(data: data), dia: data.partes.dia, c)
    }

    func fatura(_ c: Cartao, _ m: Mes) -> Fatura {
        var itens: [ItemFatura] = []

        for g in dados.gastos where g.cartaoID == c.id {
            if mesFatura(data: g.data, c) == m {
                itens.append(ItemFatura(tipo: .gasto, data: g.data, titulo: g.descricao,
                                        detalhe: g.categoria, valor: g.valor, refID: g.id, cartao: c))
            }
        }

        for p in dados.parceladas where p.cartaoID == c.id {
            let k = m.ym - mesFatura(data: p.data, c).ym
            if k >= 0 && k < p.parcelas {
                itens.append(ItemFatura(tipo: .parcela, data: p.data, titulo: p.descricao,
                                        detalhe: "Parcela \(k + 1)/\(p.parcelas)", valor: p.valorParcela,
                                        refID: p.id, cartao: c))
            }
        }

        for s in dados.assinaturas where s.cartaoID == c.id && s.ativa {
            for cal in (m.ym - 3)...(m.ym + 1) {
                let calMes = Mes(ym: cal)
                if mesFatura(calMes, dia: s.dia, c) != m { continue }
                if s.anual && calMes.numero != s.mes { continue }
                itens.append(ItemFatura(tipo: .assinatura,
                                        data: dataValida(calMes.ano, calMes.numero, s.dia),
                                        titulo: s.nome, detalhe: s.anual ? "Assinatura anual" : "Assinatura",
                                        valor: s.valor, refID: s.id, cartao: c))
            }
        }

        itens.sort { $0.data < $1.data }
        return Fatura(cartao: c, itens: itens)
    }

    func indiceFinanciamento(_ f: Financiamento, _ m: Mes) -> Int? {
        let k = m.ym - Mes(data: f.primeira).ym
        return (k >= 0 && k < f.parcelas) ? k : nil
    }

    func resumo(_ m: Mes) -> ResumoMes {
        let faturas = dados.cartoes.map { fatura($0, m) }
        let avulsas = dados.assinaturas.filter { s in
            guard s.ativa, s.cartaoID == nil || cartao(s.cartaoID) == nil else { return false }
            if s.anual && m.numero != s.mes { return false }
            return true
        }
        var fins: [ParcelaFin] = []
        for f in dados.financiamentos {
            if let k = indiceFinanciamento(f, m) { fins.append(ParcelaFin(fin: f, k: k)) }
        }
        let semCartao = dados.gastos
            .filter { $0.cartaoID == nil && Mes(data: $0.data) == m }
            .sorted { $0.data < $1.data }
        return ResumoMes(faturas: faturas, assinaturasAvulsas: avulsas, financiamentos: fins, semCartao: semCartao)
    }

    /// Gastos do mês pagos sem cartão, no formato das linhas de lançamento.
    func itensSemCartao(_ m: Mes) -> [ItemFatura] {
        resumo(m).semCartao.map { g in
            ItemFatura(tipo: .gasto, data: g.data, titulo: g.descricao,
                       detalhe: "\(g.categoria) · \(nomeForma(g.forma))",
                       valor: g.valor, refID: g.id, cartao: nil)
        }
    }

    func vencimentos(_ m: Mes) -> [Vencimento] {
        let r = resumo(m)
        var lista: [Vencimento] = []
        for f in r.faturas where f.total > 0 {
            lista.append(Vencimento(dia: f.cartao.vencimento, titulo: "Fatura \(f.cartao.nome)", valor: f.total))
        }
        for s in r.assinaturasAvulsas {
            lista.append(Vencimento(dia: s.dia, titulo: s.nome, valor: s.valor))
        }
        for x in r.financiamentos {
            lista.append(Vencimento(dia: x.fin.primeira.partes.dia, titulo: x.fin.nome, valor: x.fin.parcela))
        }
        return lista.sorted { $0.dia < $1.dia }
    }

    func proximosMeses(_ m: Mes, quantidade: Int = 6) -> [PontoMes] {
        (0..<quantidade).map { i in
            let alvo = m.somando(i)
            return PontoMes(mes: alvo, total: resumo(alvo).total)
        }
    }

    /// Fatura atual + parcelas que ainda vão cair nas próximas faturas.
    func comprometido(_ c: Cartao, _ m: Mes) -> Double {
        let atual = fatura(c, m).total
        var futuras = 0.0
        for p in dados.parceladas where p.cartaoID == c.id {
            let k = m.ym - mesFatura(data: p.data, c).ym
            let restantes = k < 0 ? p.parcelas : max(0, p.parcelas - 1 - k)
            futuras += Double(restantes) * p.valorParcela
        }
        return atual + futuras
    }

    func gastosPorCategoria(_ m: Mes) -> [CategoriaTotal] {
        var soma: [String: Double] = [:]
        for c in dados.cartoes {
            for item in fatura(c, m).itens where item.tipo == .gasto {
                soma[item.detalhe, default: 0] += item.valor
            }
        }
        for g in resumo(m).semCartao {
            soma[g.categoria, default: 0] += g.valor
        }
        return soma.map { CategoriaTotal(categoria: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }
    }

    // MARK: Exemplo

    static func exemplo() -> Dados {
        let hoje = Date().partes
        let anterior = Mes.atual.somando(-1)
        let c1 = Cartao(nome: "Nubank (exemplo)", limite: 8000, fechamento: 3, vencimento: 10, corIndex: 2)
        let c2 = Cartao(nome: "Itaú Visa (exemplo)", limite: 5000, fechamento: 20, vencimento: 27, corIndex: 4)

        var x = Dados()
        x.exemplo = true
        x.renda = 7500
        x.cartoes = [c1, c2]
        x.gastos = [
            Gasto(cartaoID: c1.id, data: dataValida(hoje.ano, hoje.mes, 5), descricao: "Mercado", categoria: "Mercado", valor: 312.40),
            Gasto(cartaoID: c1.id, data: dataValida(hoje.ano, hoje.mes, 9), descricao: "Farmácia", categoria: "Saúde", valor: 86.90),
            Gasto(cartaoID: c2.id, data: dataValida(hoje.ano, hoje.mes, 12), descricao: "Posto de gasolina", categoria: "Transporte", valor: 220),
            Gasto(cartaoID: c2.id, data: dataValida(hoje.ano, hoje.mes, 14), descricao: "Jantar", categoria: "Restaurante", valor: 148.50),
            Gasto(cartaoID: nil, data: dataValida(hoje.ano, hoje.mes, 7), descricao: "Feira", categoria: "Mercado", valor: 64, forma: "pix"),
            Gasto(cartaoID: nil, data: dataValida(hoje.ano, hoje.mes, 11), descricao: "Barbeiro", categoria: "Outros", valor: 45, forma: "dinheiro")
        ]
        x.parceladas = [
            Parcelada(cartaoID: c1.id, descricao: "Notebook", total: 4200, parcelas: 10, data: dataValida(anterior.ano, anterior.numero, 15)),
            Parcelada(cartaoID: c2.id, descricao: "Geladeira", total: 3000, parcelas: 6, data: dataValida(hoje.ano, hoje.mes, 2))
        ]
        x.assinaturas = [
            Assinatura(nome: "Streaming de vídeo", valor: 39.90, anual: false, dia: 8, mes: 1, cartaoID: c1.id, ativa: true),
            Assinatura(nome: "Música", valor: 21.90, anual: false, dia: 15, mes: 1, cartaoID: c2.id, ativa: true),
            Assinatura(nome: "Academia", valor: 119, anual: false, dia: 5, mes: 1, cartaoID: nil, ativa: true),
            Assinatura(nome: "Antivírus", valor: 240, anual: true, dia: 12, mes: hoje.mes, cartaoID: c1.id, ativa: true)
        ]
        let inicioFin = Mes.atual.somando(-14)
        x.financiamentos = [
            Financiamento(nome: "Financiamento do carro (exemplo)", valorFinanciado: 42000, juros: 1.49,
                          parcela: 1180, parcelas: 48, pagas: 14,
                          primeira: dataValida(inicioFin.ano, inicioFin.numero, 10))
        ]
        return x
    }
}
