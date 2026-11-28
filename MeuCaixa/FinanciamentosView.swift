import SwiftUI

struct FinanciamentosView: View {
    @EnvironmentObject var store: Store
    @Binding var mes: Mes

    @State private var mostraForm = false
    @State private var edit: Financiamento? = nil

    var body: some View {
        let fins = store.dados.financiamentos
        let doMes = fins.reduce(0.0) { acc, f in
            store.indiceFinanciamento(f, mes) != nil ? acc + f.parcela : acc
        }
        let restante = fins.reduce(0.0) { $0 + Double($1.restantes) * $1.parcela }

        TelaBase(cor: Secao.financiamentos.cor, topo: {
            VStack(spacing: 12) {
                CabecalhoTela(titulo: "Financiamentos", cor: Secao.financiamentos.cor) {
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
                LabeledContent("Parcelas em \(mes.nome)", value: doMes.brl)
                LabeledContent("Soma das parcelas restantes", value: restante.brl)
            }

            ForEach(fins) { f in
                secao(f)
            }

            if fins.isEmpty {
                Section {
                    Text("Nenhum financiamento cadastrado.").foregroundStyle(.secondary)
                }
            }

            Section {
                Text("O saldo mostrado é a soma das parcelas que faltam. O saldo devedor real, para quitar antes do prazo, é informado pelo banco.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        })
        .sheet(isPresented: $mostraForm) {
            FinanciamentoForm(item: edit).environmentObject(store)
        }
    }

    private func secao(_ f: Financiamento) -> some View {
        let pagas = min(f.pagas, f.parcelas)
        let inicio = Mes(data: f.primeira)
        let proxima = inicio.somando(pagas)
        let dia = f.primeira.partes.dia
        let proximaTexto = f.restantes > 0
            ? String(format: "Próxima parcela em %02d/%02d/%d", dia, proxima.numero, proxima.ano)
            : "Contrato quitado"

        return Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(f.nome).font(.headline)
                Text(proximaTexto).font(.caption).foregroundStyle(.secondary)
                ProgressView(value: Double(pagas), total: Double(max(f.parcelas, 1)))
                    .tint(Secao.financiamentos.cor)
            }
            .padding(.vertical, 2)
            LabeledContent("Parcela", value: f.parcela.brl)
            LabeledContent("Pagas", value: "\(pagas) de \(f.parcelas)")
            LabeledContent("Faltam", value: "\(f.restantes) · \((Double(f.restantes) * f.parcela).brl)")
            if let v = f.valorFinanciado {
                LabeledContent("Valor financiado", value: v.brl)
            }
            if let j = f.juros {
                LabeledContent("Juros", value: String(format: "%.2f%% ao mês", j).replacingOccurrences(of: ".", with: ","))
            }
            LabeledContent("Termina em", value: inicio.somando(f.parcelas - 1).curtoComAno)
            HStack {
                Button("Registrar pagamento") { store.pagar(f) }
                    .disabled(f.restantes == 0)
                Spacer()
                Button("Desfazer") { store.desfazerPagamento(f) }
                    .disabled(pagas == 0)
                Spacer()
                Button("Editar") {
                    edit = f
                    mostraForm = true
                }
            }
            .buttonStyle(.borderless)
        }
    }
}
