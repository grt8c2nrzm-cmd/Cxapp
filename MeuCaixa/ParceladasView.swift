import SwiftUI

struct ParceladasView: View {
    @EnvironmentObject var store: Store
    @Binding var mes: Mes

    @State private var mostraForm = false
    @State private var edit: Parcelada? = nil

    /// Posição (0 = primeira parcela) da compra no mês selecionado.
    private func indice(_ p: Parcelada) -> Int? {
        guard let c = store.cartao(p.cartaoID) else { return nil }
        return mes.ym - store.mesFatura(data: p.data, c).ym
    }

    var body: some View {
        let compras = store.dados.parceladas
            .filter { store.cartao($0.cartaoID) != nil }
            .sorted { $0.data > $1.data }
        let mensal = compras.reduce(0.0) { acc, p in
            guard let k = indice(p), k >= 0, k < p.parcelas else { return acc }
            return acc + p.valorParcela
        }
        let restante = compras.reduce(0.0) { acc, p in
            guard let k = indice(p) else { return acc }
            let pagas = max(0, min(p.parcelas, k + 1))
            return acc + Double(p.parcelas - pagas) * p.valorParcela
        }

        TelaBase(cor: Secao.parceladas.cor, topo: {
            VStack(spacing: 12) {
                CabecalhoTela(titulo: "Parceladas", cor: Secao.parceladas.cor) {
                    Button {
                        edit = nil
                        mostraForm = true
                    } label: {
                        IconeRedondo(nome: "plus")
                    }
                }
                SeletorMes(mes: $mes)
            }
            .padding(.horizontal, 20)
        }, conteudo: {
            Section {
                LabeledContent("Parcelas em \(mes.nome)", value: mensal.brl)
                LabeledContent("Ainda a pagar", value: restante.brl)
            }

            Section("Compras") {
                ForEach(compras) { p in
                    Button {
                        edit = p
                        mostraForm = true
                    } label: {
                        linha(p)
                    }
                    .buttonStyle(.plain)
                }
                if compras.isEmpty {
                    Text("Nenhuma compra parcelada cadastrada.").foregroundStyle(.secondary)
                }
            }
        })
        .sheet(isPresented: $mostraForm) {
            ParceladaForm(item: edit, cartaoPadrao: store.dados.cartoes.first?.id)
                .environmentObject(store)
        }
    }

    @ViewBuilder
    private func linha(_ p: Parcelada) -> some View {
        if let c = store.cartao(p.cartaoID), let k = indice(p) {
            let primeira = store.mesFatura(data: p.data, c)
            let pagas = max(0, min(p.parcelas, k + 1))
            let restam = p.parcelas - pagas
            let status = k < 0 ? "começa em \(primeira.curtoComAno)"
                : (k >= p.parcelas ? "quitada" : "parcela \(k + 1)/\(p.parcelas)")
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(p.descricao).font(.headline)
                    Spacer()
                    Text(p.valorParcela.brl).monospacedDigit().bold()
                }
                HStack(spacing: 6) {
                    Circle().fill(c.cor).frame(width: 8, height: 8)
                    Text("\(c.nome) · \(status)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                ProgressView(value: Double(pagas), total: Double(max(p.parcelas, 1)))
                    .tint(Secao.parceladas.cor)
                Text("Faltam \(restam) · \((Double(restam) * p.valorParcela).brl) · termina em \(primeira.somando(p.parcelas - 1).curtoComAno) · total \(p.total.brl)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
    }
}
