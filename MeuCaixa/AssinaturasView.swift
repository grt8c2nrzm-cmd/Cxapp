import SwiftUI

struct AssinaturasView: View {
    @EnvironmentObject var store: Store

    @State private var mostraForm = false
    @State private var edit: Assinatura? = nil

    var body: some View {
        let lista = store.dados.assinaturas.sorted {
            if $0.ativa != $1.ativa { return $0.ativa }
            return $0.valorMensal > $1.valorMensal
        }
        let mensal = store.dados.assinaturas.filter { $0.ativa }.reduce(0.0) { $0 + $1.valorMensal }
        let qtd = store.dados.assinaturas.filter { $0.ativa }.count

        TelaBase(cor: Secao.assinaturas.cor, topo: {
            CabecalhoTela(titulo: "Assinaturas", cor: Secao.assinaturas.cor) {
                Button {
                    edit = nil
                    mostraForm = true
                } label: {
                    IconeRedondo(nome: "plus")
                }
            }
            .padding(.horizontal, 20)
        }, conteudo: {
            Section {
                LabeledContent("Custo por mês", value: mensal.brl)
                LabeledContent("Custo em 12 meses", value: (mensal * 12).brl)
                LabeledContent("Ativas", value: "\(qtd)")
            }

            Section("Assinaturas") {
                ForEach(lista) { a in
                    Button {
                        edit = a
                        mostraForm = true
                    } label: {
                        linha(a)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button {
                            store.alternar(a)
                        } label: {
                            Text(a.ativa ? "Pausar" : "Reativar")
                        }
                        .tint(.orange)
                    }
                }
                if lista.isEmpty {
                    Text("Nenhuma assinatura cadastrada.").foregroundStyle(.secondary)
                }
            }

            Section {
                Text("Assinaturas pagas no cartão entram na fatura. As demais entram direto no total do mês. Deslize uma linha para pausar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        })
        .sheet(isPresented: $mostraForm) {
            AssinaturaForm(item: edit).environmentObject(store)
        }
    }

    private func linha(_ a: Assinatura) -> some View {
        let cartao = store.cartao(a.cartaoID)
        let quando = a.anual
            ? "anual, \(Mes.nomes[(a.mes - 1) % 12]) dia \(a.dia)"
            : "mensal, dia \(a.dia)"
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(a.nome).font(.headline)
                    if !a.ativa {
                        Text("pausada")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: Capsule())
                    }
                }
                Text("\(quando) · \(cartao?.nome ?? "fora do cartão")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(a.valor.brl).monospacedDigit().bold()
                if a.anual {
                    Text("\(a.valorMensal.brl)/mês")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .opacity(a.ativa ? 1 : 0.5)
        .contentShape(Rectangle())
    }
}
