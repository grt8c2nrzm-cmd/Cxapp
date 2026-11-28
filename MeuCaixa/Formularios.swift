import SwiftUI

// MARK: - Renda

struct RendaForm: View {
    @EnvironmentObject var store: Store
    @State private var texto: String

    init(rendaAtual: Double) {
        _texto = State(initialValue: rendaAtual > 0 ? textoValor(rendaAtual) : "")
    }

    var body: some View {
        FormShell(titulo: "Renda mensal", podeSalvar: true, salvar: {
            store.dados.renda = parseValor(texto) ?? 0
        }) {
            Section("Quanto você recebe por mês") {
                TextField("R$ 0,00", text: $texto).keyboardType(.decimalPad)
            }
        }
    }
}

// MARK: - Cartão

struct CartaoForm: View {
    @EnvironmentObject var store: Store
    let item: Cartao?
    @State private var nome: String
    @State private var limite: String
    @State private var fechamento: Int
    @State private var vencimento: Int
    @State private var cor: Int

    init(item: Cartao?) {
        self.item = item
        _nome = State(initialValue: item?.nome ?? "")
        _limite = State(initialValue: item == nil ? "" : textoValor(item?.limite))
        _fechamento = State(initialValue: item?.fechamento ?? 3)
        _vencimento = State(initialValue: item?.vencimento ?? 10)
        _cor = State(initialValue: item?.corIndex ?? 0)
    }

    var body: some View {
        FormShell(
            titulo: item == nil ? "Novo cartão" : "Editar cartão",
            podeSalvar: !nome.trimmingCharacters(in: .whitespaces).isEmpty,
            textoExcluir: "Excluir cartão",
            salvar: {
                var c = item ?? Cartao(nome: "", limite: 0, fechamento: 3, vencimento: 10, corIndex: 0)
                c.nome = nome.trimmingCharacters(in: .whitespaces)
                c.limite = parseValor(limite) ?? 0
                c.fechamento = fechamento
                c.vencimento = vencimento
                c.corIndex = cor
                store.upsert(c, in: \.cartoes)
            },
            excluir: item == nil ? nil : {
                if let i = item { store.removerCartao(i) }
            }
        ) {
            Section {
                TextField("Nome do cartão", text: $nome)
                TextField("Limite (R$)", text: $limite).keyboardType(.decimalPad)
            }
            Section("Fatura") {
                Picker("Dia do fechamento", selection: $fechamento) {
                    ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                }
                Picker("Dia do vencimento", selection: $vencimento) {
                    ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                }
            }
            Section("Cor") {
                HStack(spacing: 14) {
                    ForEach(0..<coresCartao.count, id: \.self) { i in
                        Circle()
                            .fill(coresCartao[i])
                            .frame(width: 30, height: 30)
                            .overlay(Circle().stroke(Color.primary, lineWidth: cor == i ? 3 : 0))
                            .onTapGesture { cor = i }
                            .accessibilityLabel(nomesCores[i])
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

// MARK: - Gasto

struct GastoForm: View {
    @EnvironmentObject var store: Store
    let item: Gasto?
    @State private var descricao: String
    @State private var valor: String
    @State private var data: Date
    @State private var noCartao: Bool
    @State private var cartaoID: UUID?
    @State private var forma: String
    @State private var categoria: String

    init(item: Gasto?, cartaoPadrao: UUID?) {
        self.item = item
        _descricao = State(initialValue: item?.descricao ?? "")
        _valor = State(initialValue: item == nil ? "" : textoValor(item?.valor))
        _data = State(initialValue: item?.data ?? Date())
        _noCartao = State(initialValue: item != nil ? item?.cartaoID != nil : cartaoPadrao != nil)
        _cartaoID = State(initialValue: item?.cartaoID ?? cartaoPadrao)
        _forma = State(initialValue: (item?.cartaoID == nil ? item?.forma : nil) ?? "pix")
        _categoria = State(initialValue: item?.categoria ?? "Outros")
    }

    var body: some View {
        FormShell(
            titulo: item == nil ? "Novo gasto" : "Editar gasto",
            podeSalvar: !descricao.trimmingCharacters(in: .whitespaces).isEmpty
                && (parseValor(valor) ?? 0) > 0 && (!noCartao || cartaoID != nil),
            salvar: {
                var g = item ?? Gasto(cartaoID: nil, data: data, descricao: "", categoria: categoria, valor: 0)
                g.cartaoID = noCartao ? cartaoID : nil
                g.forma = noCartao ? "cartao" : forma
                g.data = data
                g.descricao = descricao.trimmingCharacters(in: .whitespaces)
                g.categoria = categoria
                g.valor = parseValor(valor) ?? 0
                store.upsert(g, in: \.gastos)
            },
            excluir: item == nil ? nil : {
                if let i = item { store.remover(i, de: \.gastos) }
            }
        ) {
            Section {
                TextField("Descrição", text: $descricao)
                TextField("Valor (R$)", text: $valor).keyboardType(.decimalPad)
                DatePicker("Data da compra", selection: $data, displayedComponents: .date)
            }
            Section("Como você pagou?") {
                Picker("Como você pagou?", selection: $noCartao) {
                    Text("No cartão").tag(true)
                    Text("Sem cartão").tag(false)
                }
                .pickerStyle(.segmented)
                if noCartao {
                    if store.dados.cartoes.isEmpty {
                        Text("Cadastre um cartão na aba Cartões ou escolha Sem cartão.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Cartão", selection: $cartaoID) {
                            ForEach(store.dados.cartoes) { c in
                                Text(c.nome).tag(Optional(c.id))
                            }
                        }
                    }
                } else {
                    Picker("Forma de pagamento", selection: $forma) {
                        ForEach(formasSemCartao) { f in
                            Text(f.nome).tag(f.id)
                        }
                    }
                }
            }
            Section {
                Picker("Categoria", selection: $categoria) {
                    ForEach(categorias, id: \.self) { Text($0).tag($0) }
                }
            }
        }
    }
}

// MARK: - Compra parcelada

struct ParceladaForm: View {
    @EnvironmentObject var store: Store
    let item: Parcelada?
    @State private var descricao: String
    @State private var total: String
    @State private var parcelas: Int
    @State private var data: Date
    @State private var cartaoID: UUID?

    init(item: Parcelada?, cartaoPadrao: UUID?) {
        self.item = item
        _descricao = State(initialValue: item?.descricao ?? "")
        _total = State(initialValue: item == nil ? "" : textoValor(item?.total))
        _parcelas = State(initialValue: item?.parcelas ?? 10)
        _data = State(initialValue: item?.data ?? Date())
        _cartaoID = State(initialValue: item?.cartaoID ?? cartaoPadrao)
    }

    var body: some View {
        FormShell(
            titulo: item == nil ? "Nova compra parcelada" : "Editar compra",
            podeSalvar: !descricao.trimmingCharacters(in: .whitespaces).isEmpty
                && (parseValor(total) ?? 0) > 0 && cartaoID != nil,
            salvar: {
                guard let cid = cartaoID else { return }
                var p = item ?? Parcelada(cartaoID: cid, descricao: "", total: 0, parcelas: parcelas, data: data)
                p.cartaoID = cid
                p.descricao = descricao.trimmingCharacters(in: .whitespaces)
                p.total = parseValor(total) ?? 0
                p.parcelas = parcelas
                p.data = data
                store.upsert(p, in: \.parceladas)
            },
            excluir: item == nil ? nil : {
                if let i = item { store.remover(i, de: \.parceladas) }
            }
        ) {
            Section {
                TextField("O que foi comprado", text: $descricao)
                TextField("Valor total (R$)", text: $total).keyboardType(.decimalPad)
                Stepper("Parcelas: \(parcelas)", value: $parcelas, in: 2...120)
                DatePicker("Data da compra", selection: $data, displayedComponents: .date)
            }
            Section {
                Picker("Cartão", selection: $cartaoID) {
                    ForEach(store.dados.cartoes) { c in
                        Text(c.nome).tag(Optional(c.id))
                    }
                }
                if let t = parseValor(total), t > 0 {
                    LabeledContent("Cada parcela", value: (t / Double(parcelas)).brl)
                }
            }
        }
    }
}

// MARK: - Assinatura

struct AssinaturaForm: View {
    @EnvironmentObject var store: Store
    let item: Assinatura?
    @State private var nome: String
    @State private var valor: String
    @State private var anual: Bool
    @State private var dia: Int
    @State private var mes: Int
    @State private var cartaoID: UUID?
    @State private var ativa: Bool

    init(item: Assinatura?) {
        self.item = item
        _nome = State(initialValue: item?.nome ?? "")
        _valor = State(initialValue: item == nil ? "" : textoValor(item?.valor))
        _anual = State(initialValue: item?.anual ?? false)
        _dia = State(initialValue: item?.dia ?? 5)
        _mes = State(initialValue: item?.mes ?? Mes.atual.numero)
        _cartaoID = State(initialValue: item?.cartaoID)
        _ativa = State(initialValue: item?.ativa ?? true)
    }

    var body: some View {
        FormShell(
            titulo: item == nil ? "Nova assinatura" : "Editar assinatura",
            podeSalvar: !nome.trimmingCharacters(in: .whitespaces).isEmpty && (parseValor(valor) ?? 0) > 0,
            salvar: {
                var a = item ?? Assinatura(nome: "", valor: 0, anual: false, dia: 5, mes: 1, cartaoID: nil, ativa: true)
                a.nome = nome.trimmingCharacters(in: .whitespaces)
                a.valor = parseValor(valor) ?? 0
                a.anual = anual
                a.dia = dia
                a.mes = mes
                a.cartaoID = cartaoID
                a.ativa = ativa
                store.upsert(a, in: \.assinaturas)
            },
            excluir: item == nil ? nil : {
                if let i = item { store.remover(i, de: \.assinaturas) }
            }
        ) {
            Section {
                TextField("Nome", text: $nome)
                TextField("Valor (R$)", text: $valor).keyboardType(.decimalPad)
                Toggle("Cobrança anual", isOn: $anual)
                Picker("Dia da cobrança", selection: $dia) {
                    ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
                }
                if anual {
                    Picker("Mês da cobrança", selection: $mes) {
                        ForEach(1...12, id: \.self) { Text(Mes.nomes[$0 - 1].capitalized).tag($0) }
                    }
                }
            }
            Section {
                Picker("Paga com", selection: $cartaoID) {
                    Text("Fora do cartão").tag(UUID?.none)
                    ForEach(store.dados.cartoes) { c in
                        Text(c.nome).tag(Optional(c.id))
                    }
                }
                Toggle("Assinatura ativa", isOn: $ativa)
            }
        }
    }
}

// MARK: - Financiamento

struct FinanciamentoForm: View {
    @EnvironmentObject var store: Store
    let item: Financiamento?
    @State private var nome: String
    @State private var valorFin: String
    @State private var juros: String
    @State private var parcela: String
    @State private var parcelas: Int
    @State private var pagas: Int
    @State private var primeira: Date

    init(item: Financiamento?) {
        self.item = item
        _nome = State(initialValue: item?.nome ?? "")
        _valorFin = State(initialValue: textoValor(item?.valorFinanciado))
        _juros = State(initialValue: textoValor(item?.juros))
        _parcela = State(initialValue: item == nil ? "" : textoValor(item?.parcela))
        _parcelas = State(initialValue: item?.parcelas ?? 48)
        _pagas = State(initialValue: item?.pagas ?? 0)
        _primeira = State(initialValue: item?.primeira ?? Date())
    }

    var body: some View {
        FormShell(
            titulo: item == nil ? "Novo financiamento" : "Editar financiamento",
            podeSalvar: !nome.trimmingCharacters(in: .whitespaces).isEmpty && (parseValor(parcela) ?? 0) > 0,
            salvar: {
                var f = item ?? Financiamento(nome: "", valorFinanciado: nil, juros: nil, parcela: 0,
                                              parcelas: parcelas, pagas: 0, primeira: primeira)
                f.nome = nome.trimmingCharacters(in: .whitespaces)
                f.valorFinanciado = parseValor(valorFin)
                f.juros = parseValor(juros)
                f.parcela = parseValor(parcela) ?? 0
                f.parcelas = parcelas
                f.pagas = min(pagas, parcelas)
                f.primeira = primeira
                store.upsert(f, in: \.financiamentos)
            },
            excluir: item == nil ? nil : {
                if let i = item { store.remover(i, de: \.financiamentos) }
            }
        ) {
            Section {
                TextField("Nome (carro, imóvel, empréstimo)", text: $nome)
                TextField("Valor financiado (R$)", text: $valorFin).keyboardType(.decimalPad)
                TextField("Juros ao mês (%)", text: $juros).keyboardType(.decimalPad)
            }
            Section("Parcelas") {
                TextField("Valor da parcela (R$)", text: $parcela).keyboardType(.decimalPad)
                Stepper("Total de parcelas: \(parcelas)", value: $parcelas, in: 1...600)
                Stepper("Já pagas: \(pagas)", value: $pagas, in: 0...parcelas)
                DatePicker("Vencimento da 1ª parcela", selection: $primeira, displayedComponents: .date)
            }
        }
    }
}
