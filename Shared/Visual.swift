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

// MARK: - Limão 2D minimalista (logo)

struct Limao: View {
    var cor: Color
    var tamanho: CGFloat = 56

    /// Silhueta de uma cor só e uma folha.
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
    var margem: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.width / 2 - margem
        let cx = rect.midX
        let cy = rect.maxY - margem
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
    var espessura: CGFloat = 16

    @Environment(\.accessibilityReduceMotion) private var reduzMovimento

    var body: some View {
        let estilo = StrokeStyle(lineWidth: espessura, lineCap: .round, lineJoin: .round)
        let margem = espessura / 2 + 2
        ZStack {
            SemiArco(margem: margem).stroke(Color.primary.opacity(0.1), style: estilo)
            SemiArco(margem: margem)
                .trim(from: 0, to: CGFloat(min(max(progresso, 0), 1)))
                .stroke(cor, style: estilo)
                .opacity(progresso > 0 ? 1 : 0)
        }
        .aspectRatio(2, contentMode: .fit)
        .animation(reduzMovimento ? nil : .easeOut(duration: 0.8), value: progresso)
    }
}

extension SnapshotFinanceiro {
    /// Verde enquanto sobra folga, laranja perto do limite, vermelho quando passa de 85%.
    var corMedidor: Color {
        fracaoGasta > 0.85 ? .red : (fracaoGasta > 0.6 ? .orange : .green)
    }
}
