import SwiftUI

// MARK: - Cores por seção (o limão muda de cor em cada tela)

enum Secao {
    case inicio, cartoes, parceladas, assinaturas, financiamentos

    var cor: Color {
        switch self {
        case .inicio: return Color(red: 0.97, green: 0.84, blue: 0.11)
        case .cartoes: return Color(red: 0.31, green: 0.61, blue: 0.97)
        case .parceladas: return Color(red: 1.0, green: 0.62, blue: 0.04)
        case .assinaturas: return Color(red: 0.70, green: 0.42, blue: 0.91)
        case .financiamentos: return Color(red: 0.20, green: 0.78, blue: 0.35)
        }
    }
}

// MARK: - Limão (logo)

struct Limao: View {
    var cor: Color
    var tamanho: CGFloat = 56

    /// Limão 2D minimalista: silhueta de uma cor só e uma folha.
    var body: some View {
        ZStack {
            Group {
                Ellipse().frame(width: 12, height: 9.2).offset(x: -24.5)
                Ellipse().frame(width: 12, height: 9.2).offset(x: 24.5)
                Ellipse().frame(width: 48, height: 38)
            }
            .foregroundStyle(cor)
            .rotationEffect(.degrees(-24))
            Ellipse()
                .fill(Color.green)
                .frame(width: 14, height: 7)
                .rotationEffect(.degrees(-35))
                .offset(x: 3, y: -19)
        }
        .frame(width: 64, height: 64)
        .scaleEffect(tamanho / 64)
        .frame(width: tamanho, height: tamanho)
        .accessibilityHidden(true)
    }
}

// MARK: - Medidor em meio círculo

struct SemiArco: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.width / 2 - 10
        let cx = rect.midX
        let cy = rect.maxY - 10
        let passos = 120
        for i in 0...passos {
            let t = Double(i) / Double(passos)
            let a = Double.pi + Double.pi * t
            let ponto = CGPoint(x: cx + r * CGFloat(cos(a)), y: cy + r * CGFloat(sin(a)))
            if i == 0 { p.move(to: ponto) } else { p.addLine(to: ponto) }
        }
        return p
    }
}

struct Medidor: View {
    var progresso: Double
    var cor: Color

    var body: some View {
        let estilo = StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round)
        ZStack {
            SemiArco().stroke(Color.primary.opacity(0.1), style: estilo)
            SemiArco()
                .trim(from: 0, to: CGFloat(min(max(progresso, 0), 1)))
                .stroke(cor, style: estilo)
                .opacity(progresso > 0 ? 1 : 0)
        }
        .aspectRatio(2, contentMode: .fit)
        .animation(.easeOut(duration: 0.8), value: progresso)
    }
}

// MARK: - Estrutura das telas: topo colorido + folha arredondada

struct TopoArredondado: Shape {
    var raio: CGFloat = 30

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.maxY))
        p.addLine(to: CGPoint(x: 0, y: raio))
        p.addQuadCurve(to: CGPoint(x: raio, y: 0), control: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: rect.maxX - raio, y: 0))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: raio), control: CGPoint(x: rect.maxX, y: 0))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct TelaBase<Topo: View, Conteudo: View>: View {
    let cor: Color
    let topo: Topo
    let conteudo: Conteudo

    init(cor: Color,
         @ViewBuilder topo: () -> Topo,
         @ViewBuilder conteudo: () -> Conteudo) {
        self.cor = cor
        self.topo = topo()
        self.conteudo = conteudo()
    }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            cor.opacity(0.22).ignoresSafeArea()
            VStack(spacing: 0) {
                topo
                    .padding(.top, 8)
                    .padding(.bottom, 18)
                List { conteudo }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .background(Color(.systemBackground))
                    .clipShape(TopoArredondado(raio: 30))
            }
        }
    }
}

struct IconeRedondo: View {
    let nome: String

    var body: some View {
        Image(systemName: nome)
            .font(.headline)
            .foregroundStyle(Color.primary)
            .frame(width: 40, height: 40)
            .background(.ultraThinMaterial, in: Circle())
    }
}

/// Limão + título grande + ações à direita.
struct CabecalhoTela<Acoes: View>: View {
    let titulo: String
    let cor: Color
    let acoes: Acoes

    init(titulo: String, cor: Color, @ViewBuilder acoes: () -> Acoes) {
        self.titulo = titulo
        self.cor = cor
        self.acoes = acoes()
    }

    var body: some View {
        HStack(spacing: 12) {
            Limao(cor: cor, tamanho: 56)
            Text(titulo).font(.largeTitle.bold())
            Spacer(minLength: 8)
            acoes
        }
    }
}

/// Seletor de mês: setas e toque no título para voltar ao mês atual.
struct SeletorMes: View {
    @Binding var mes: Mes

    var body: some View {
        HStack {
            Button { mes = mes.somando(-1) } label: {
                Image(systemName: "chevron.left").frame(width: 34, height: 34)
            }
            Spacer()
            Text(mes.titulo)
                .font(.headline)
                .onTapGesture { mes = Mes.atual }
            Spacer()
            Button { mes = mes.somando(1) } label: {
                Image(systemName: "chevron.right").frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: Capsule())
    }
}

// MARK: - Formulários

/// Estrutura comum dos formulários: título, Cancelar/Salvar e botão de excluir com confirmação.
struct FormShell<Content: View>: View {
    let titulo: String
    let podeSalvar: Bool
    let textoExcluir: String
    let salvar: () -> Void
    let excluir: (() -> Void)?
    let content: Content

    @Environment(\.dismiss) private var dismiss
    @State private var confirma = false

    init(titulo: String,
         podeSalvar: Bool,
         textoExcluir: String = "Excluir",
         salvar: @escaping () -> Void,
         excluir: (() -> Void)? = nil,
         @ViewBuilder content: () -> Content) {
        self.titulo = titulo
        self.podeSalvar = podeSalvar
        self.textoExcluir = textoExcluir
        self.salvar = salvar
        self.excluir = excluir
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form {
                content
                if excluir != nil {
                    Section {
                        Button(textoExcluir, role: .destructive) { confirma = true }
                    }
                }
            }
            .navigationTitle(titulo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        salvar()
                        dismiss()
                    }
                    .disabled(!podeSalvar)
                }
            }
            .confirmationDialog("Tem certeza? Isso não pode ser desfeito.",
                                isPresented: $confirma,
                                titleVisibility: .visible) {
                Button("Excluir", role: .destructive) {
                    excluir?()
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Linhas

/// Linha de um lançamento (cartão ou sem cartão).
struct LinhaItem: View {
    let item: ItemFatura

    var body: some View {
        HStack(spacing: 12) {
            Text(diaMes(item.data))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 42, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.titulo)
                    if item.tipo != .gasto {
                        Text(item.tipo == .parcela ? "parcelada" : "assinatura")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: Capsule())
                    }
                }
                Text("\(item.cartao?.nome ?? "Sem cartão") · \(item.detalhe)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(item.valor.brl).monospacedDigit()
        }
        .contentShape(Rectangle())
    }
}

/// Cartão colorido, no estilo da Wallet.
struct CartaoLinha: View {
    let fatura: Fatura
    let comprometido: Double
    let mes: Mes

    var body: some View {
        let c = fatura.cartao
        let uso = c.limite > 0 ? comprometido / c.limite : 0

        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(c.nome).font(.headline)
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
            }
            Text(fatura.total.brl)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .padding(.top, 8)
            HStack {
                Text("fatura de \(mes.nome)")
                Spacer()
                Text(String(format: "vence %02d/%02d", c.vencimento, mes.numero))
            }
            .font(.footnote)
            .opacity(0.85)
            if c.limite > 0 {
                ProgressView(value: min(uso, 1))
                    .tint(uso > 0.85 ? Color.yellow : Color.white)
                HStack {
                    Text("Comprometido \(comprometido.brl)")
                    Spacer()
                    Text("Limite \(c.limite.brl)")
                }
                .font(.footnote)
                .opacity(0.85)
            }
            HStack {
                Text("fecha dia \(c.fechamento)")
                Spacer()
                Text("\(fatura.itens.count) lançamentos")
            }
            .font(.footnote)
            .opacity(0.85)
        }
        .foregroundStyle(Color.white)
        .padding(16)
        .background(
            LinearGradient(colors: [c.cor.opacity(0.8), c.cor],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .contentShape(Rectangle())
    }
}
