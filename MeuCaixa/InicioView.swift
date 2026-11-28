import SwiftUI
import Charts
import UniformTypeIdentifiers

struct InicioView: View {
    @EnvironmentObject var store: Store
    @Binding var mes: Mes

    @State private var editandoRenda = false
    @State private var importando = false
    @State private var erroImportar = false
    @State private var confirmaApagar = false
    @State private var detalhes = false

    var body: some View {
        let r = store.resumo(mes)
        let renda = store.dados.renda
        let pct = renda > 0 ? r.total / renda : 0
        let corBarra: Color = pct > 0.85 ? .red : (pct > 0.6 ? .orange : .green)
        let sobra = renda - r.total

        TelaBase(cor: Secao.inicio.cor, topo: {
            topoView(pct: pct, corBarra: corBarra, renda: renda)
        }, conteudo: {
            conteudoView(r: r, renda: renda, sobra: sobra)
        })
        .sheet(isPresented: $editandoRenda) {
            RendaForm(rendaAtual: store.dados.renda).environmentObject(store)
        }
        .fileImporter(isPresented: $importando, allowedContentTypes: [.json]) { resultado in
            if case .success(let url) = resultado {
                let acesso = url.startAccessingSecurityScopedResource()
                defer { if acesso { url.stopAccessingSecurityScopedResource() } }
                var ok = false
                if let bytes = try? Data(contentsOf: url) { ok = store.importar(bytes) }
                if !ok { erroImportar = true }
            } else {
                erroImportar = true
            }
        }
        .alert("Não foi possível importar o arquivo.", isPresented: $erroImportar) {
            Button("OK", role: .cancel) {}
        }
        .confirmationDialog("Apagar todos os dados do app?",
                            isPresented: $confirmaApagar,
                            titleVisibility: .visible) {
            Button("Apagar tudo", role: .destructive) { store.limpar() }
        }
    }

    // MARK: Topo: seletor de mês, limão e medidor

    @ViewBuilder
    private func topoView(pct: Double, corBarra: Color, renda: Double) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                SeletorMes(mes: $mes)
                Menu {
                    ShareLink(item: store.arquivo) {
                        Label("Exportar backup", systemImage: "square.and.arrow.up")
                    }
                    Button { importando = true } label: {
                        Label("Importar backup", systemImage: "square.and.arrow.down")
                    }
                    Button(role: .destructive) { confirmaApagar = true } label: {
                        Label("Apagar tudo", systemImage: "trash")
                    }
                } label: {
                    IconeRedondo(nome: "ellipsis")
                }
            }
            .padding(.horizontal, 20)

            ZStack(alignment: .bottom) {
                Medidor(progresso: pct, cor: corBarra)
                Limao(cor: Secao.inicio.cor, tamanho: 84)
                    .padding(.bottom, 6)
            }
            .padding(.horizontal, 52)
            .padding(.top, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Gasto em relação à renda do mês")
            .accessibilityValue("\(Int((min(max(pct, 0), 1) * 100).rounded())) por cento")

            HStack {
                Text("R$ 0")
                Spacer()
                Text(renda > 0 ? renda.brl : "sem renda")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 56)

            Text(renda > 0 ? "\(Int((pct * 100).rounded()))%" : "—")
                .font(.system(size: 44, weight: .bold, design: .rounded))
            Text(renda > 0 ? "da renda gasta em \(mes.nome)" : "informe sua renda para ver o medidor")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Folha inferior: gasto e sobra

    @ViewBuilder
    private func conteudoView(r: ResumoMes, renda: Double, sobra: Double) -> some View {
        if store.dados.exemplo {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Dados de exemplo").font(.headline)
                    Text("Veja como o app funciona. Quando quiser, comece com os seus dados.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Começar do zero") { store.limpar() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(.vertical, 4)
            }
        }

        Section {
            LabeledContent("Gasto em \(mes.nome)", value: r.total.brl)
            LabeledContent("Renda do mês", value: renda > 0 ? renda.brl : "—")
        }

        Section {
            HStack {
                Text(renda > 0 ? (sobra >= 0 ? "Vai sobrar" : "Passou da renda") : "Sobra")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(renda > 0 ? abs(sobra).brl : "—")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(renda > 0 && sobra < 0 ? Color.red : Color.green)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .padding(.vertical, 8)
        }

        Section {
            HStack {
                Button(renda > 0 ? "Alterar renda" : "Informar renda") { editandoRenda = true }
                Spacer()
                Button(detalhes ? "Ocultar detalhes" : "Ver detalhes") { detalhes.toggle() }
            }
            .buttonStyle(.borderless)
        }

        if detalhes {
            detalhesView(r)
        }
    }

    // MARK: Detalhes (opcional)

    @ViewBuilder
    private func detalhesView(_ r: ResumoMes) -> some View {
        let vencimentos = store.vencimentos(mes)
        let pontos = store.proximosMeses(mes)
        let categoriasMes = store.gastosPorCategoria(mes)

        Section("De onde vem o total") {
            ForEach(r.faturas) { f in
                HStack(spacing: 10) {
                    Circle().fill(f.cartao.cor).frame(width: 10, height: 10)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fatura \(f.cartao.nome)")
                        Text(String(format: "vence %02d/%02d · %d lançamentos",
                                    f.cartao.vencimento, mes.numero, f.itens.count))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(f.total.brl).monospacedDigit()
                }
            }
            if !r.semCartao.isEmpty {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Gastos sem cartão")
                        Text("Pix, débito, dinheiro e boleto · \(r.semCartao.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(r.totalSemCartao.brl).monospacedDigit()
                }
            }
            if !r.assinaturasAvulsas.isEmpty {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Assinaturas fora do cartão")
                        Text(r.assinaturasAvulsas.map { $0.nome }.joined(separator: ", "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(r.totalAssinaturas.brl).monospacedDigit()
                }
            }
            ForEach(r.financiamentos) { x in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(x.fin.nome)
                        Text("parcela \(x.k + 1)/\(x.fin.parcelas)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(x.fin.parcela.brl).monospacedDigit()
                }
            }
        }

        if !vencimentos.isEmpty {
            Section("Vencimentos de \(mes.nome)") {
                ForEach(vencimentos) { v in
                    HStack {
                        Text("dia \(v.dia)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 48, alignment: .leading)
                        Text(v.titulo)
                        Spacer()
                        Text(v.valor.brl).monospacedDigit()
                    }
                }
            }
        }

        Section("Próximos 6 meses") {
            Chart(pontos) { p in
                BarMark(x: .value("Mês", p.mes.curto), y: .value("Total", p.total))
                    .foregroundStyle(p.mes == mes ? Color.accentColor : Color.accentColor.opacity(0.4))
            }
            .frame(height: 170)
            .padding(.vertical, 6)
        }

        if !categoriasMes.isEmpty {
            Section("Gastos por categoria") {
                ForEach(categoriasMes) { c in
                    HStack {
                        Text(c.categoria)
                        Spacer()
                        Text(c.total.brl).monospacedDigit()
                    }
                }
            }
        }
    }
}
