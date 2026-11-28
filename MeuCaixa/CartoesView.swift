import SwiftUI

enum FiltroCartao: Hashable {
    case todos
    case semCartao
    case cartao(UUID)
}

struct CartoesView: View {
    @EnvironmentObject var store: Store
    @Binding var mes: Mes

    @State private var filtro: FiltroCartao = .todos
    @State private var mostraCartao = false
    @State private var cartaoEdit: Cartao? = nil
    @State private var mostraGasto = false
    @State private var gastoEdit: Gasto? = nil

    private var cartaoPadrao: UUID? {
        switch filtro {
        case .cartao(let id): return id
        case .semCartao: return nil
        case .todos: return store.dados.cartoes.first?.id
        }
    }

    private func itensDoFiltro(_ faturas: [Fatura]) -> [ItemFatura] {
        var itens: [ItemFatura] = []
        for f in faturas {
            switch filtro {
            case .todos: itens += f.itens
            case .semCartao: break
            case .cartao(let id): if f.cartao.id == id { itens += f.itens }
            }
        }
        if filtro == .todos || filtro == .semCartao {
            itens += store.itensSemCartao(mes)
        }
        return itens.sorted { $0.data < $1.data }
    }

    var body: some View {
        let faturas = store.dados.cartoes.map { store.fatura($0, mes) }
        let itens = itensDoFiltro(faturas)
        let totalItens = itens.reduce(0.0) { $0 + $1.valor }

        TelaBase(cor: Secao.cartoes.cor, topo: {
            VStack(spacing: 12) {
                CabecalhoTela(titulo: "Cartões", cor: Secao.cartoes.cor) {
                    Menu {
                        Button {
                            gastoEdit = nil
                            mostraGasto = true
                        } label: {
                            Label("Novo gasto", systemImage: "plus.circle")
                        }
                        Button {
                            cartaoEdit = nil
                            mostraCartao = true
                        } label: {
                            Label("Novo cartão", systemImage: "creditcard")
                        }
                    } label: {
                        IconeRedondo(nome: "plus")
                    }
                }
                SeletorMes(mes: $mes)
            }
            .padding(.horizontal, 20)
        }, conteudo: {
            if store.dados.cartoes.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "creditcard")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Cadastre seu primeiro cartão para lançar gastos no cartão.")
                            .multilineTextAlignment(.center)
                        Button("Adicionar cartão") {
                            cartaoEdit = nil
                            mostraCartao = true
                        }
                        .buttonStyle(.borderedProminent)
                        Button("Gasto sem cartão") {
                            gastoEdit = nil
                            mostraGasto = true
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            } else {
                Section {
                    ForEach(faturas) { f in
                        Button {
                            cartaoEdit = f.cartao
                            mostraCartao = true
                        } label: {
                            CartaoLinha(fatura: f,
                                        comprometido: store.comprometido(f.cartao, mes),
                                        mes: mes)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    }
                }
            }

            Section {
                Picker("Mostrar", selection: $filtro) {
                    Text("Todos").tag(FiltroCartao.todos)
                    Text("Sem cartão").tag(FiltroCartao.semCartao)
                    ForEach(store.dados.cartoes) { c in
                        Text(c.nome).tag(FiltroCartao.cartao(c.id))
                    }
                }
            }

            Section("Lançamentos · \(totalItens.brl)") {
                ForEach(itens) { item in
                    if item.tipo == .gasto {
                        Button {
                            gastoEdit = store.dados.gastos.first { $0.id == item.refID }
                            mostraGasto = true
                        } label: {
                            LinhaItem(item: item)
                        }
                        .buttonStyle(.plain)
                    } else {
                        LinhaItem(item: item)
                    }
                }
                if itens.isEmpty {
                    Text("Nenhum lançamento neste mês.").foregroundStyle(.secondary)
                }
                Button {
                    gastoEdit = nil
                    mostraGasto = true
                } label: {
                    Label("Novo gasto", systemImage: "plus.circle.fill")
                }
            }

            Section {
                Text("A fatura segue o dia de fechamento: compras depois do fechamento entram na fatura seguinte. Gastos sem cartão (Pix, débito, dinheiro) entram direto no mês em que foram feitos.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        })
        .sheet(isPresented: $mostraCartao) {
            CartaoForm(item: cartaoEdit).environmentObject(store)
        }
        .sheet(isPresented: $mostraGasto) {
            GastoForm(item: gastoEdit, cartaoPadrao: cartaoPadrao).environmentObject(store)
        }
    }
}
