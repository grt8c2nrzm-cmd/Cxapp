import SwiftUI
import WidgetKit

// Widget "Disponível para gastar".
// O mesmo código gera o widget do iPhone (tela de início e de bloqueio) e a complicação do Apple Watch.

struct Entrada: TimelineEntry {
    let date: Date
    let snapshot: SnapshotFinanceiro?
}

struct Provedor: TimelineProvider {
    func placeholder(in context: Context) -> Entrada {
        Entrada(date: Date(), snapshot: .exemplo)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entrada) -> Void) {
        let s = Compartilhado.ler() ?? (context.isPreview ? .exemplo : nil)
        completion(Entrada(date: Date(), snapshot: s))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entrada>) -> Void) {
        let entrada = Entrada(date: Date(), snapshot: Compartilhado.ler())
        let proxima = Date().addingTimeInterval(30 * 60)
        completion(Timeline(entries: [entrada], policy: .after(proxima)))
    }
}

@main
struct MeuCaixaWidgets: WidgetBundle {
    var body: some Widget {
        DisponivelWidget()
    }
}

struct DisponivelWidget: Widget {
    let kind = "MeuCaixaDisponivel"

    private var familias: [WidgetFamily] {
        #if os(watchOS)
        return [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        #else
        return [.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline]
        #endif
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provedor()) { entrada in
            VistaWidget(entrada: entrada)
                .containerBackground(for: .widget) { FundoWidget() }
        }
        .configurationDisplayName("Disponível para gastar")
        .description("Quanto ainda sobra da sua renda neste mês.")
        .supportedFamilies(familias)
    }
}

struct FundoWidget: View {
    var body: some View {
        ZStack {
            #if os(watchOS)
            Color.black
            #else
            Color(.systemBackground)
            #endif
            Secao.inicio.cor.opacity(0.22)
        }
    }
}

struct VistaWidget: View {
    @Environment(\.widgetFamily) private var familia
    let entrada: Entrada

    var body: some View {
        if let s = entrada.snapshot {
            conteudo(s)
        } else {
            VStack(spacing: 4) {
                Limao(cor: Secao.inicio.cor, tamanho: 34)
                Text("Abra o Meu Caixa")
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder
    private func conteudo(_ s: SnapshotFinanceiro) -> some View {
        switch familia {
        case .accessoryCircular:
            Circular(s: s)
        case .accessoryRectangular:
            Retangular(s: s)
        case .accessoryInline:
            Text("Disponível \(s.disponivel.brl)")
        #if !os(watchOS)
        case .systemMedium:
            Medio(s: s)
        #endif
        default:
            Pequeno(s: s)
        }
    }
}

// MARK: - Tela de início do iPhone

private struct Pequeno: View {
    let s: SnapshotFinanceiro

    var body: some View {
        VStack(spacing: 2) {
            ZStack(alignment: .bottom) {
                Medidor(progresso: s.fracaoGasta, cor: s.corMedidor, espessura: 9)
                    .widgetAccentable()
                Limao(cor: Secao.inicio.cor, tamanho: 38)
                    .padding(.bottom, 2)
            }
            Text(s.disponivel >= 0 ? "Disponível" : "Acima da renda")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(s.disponivel.brl)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .widgetAccentable()
        }
    }
}

private struct Medio: View {
    let s: SnapshotFinanceiro

    var body: some View {
        HStack(spacing: 16) {
            ZStack(alignment: .bottom) {
                Medidor(progresso: s.fracaoGasta, cor: s.corMedidor, espessura: 12)
                    .widgetAccentable()
                Limao(cor: Secao.inicio.cor, tamanho: 52)
                    .padding(.bottom, 4)
            }
            .frame(maxWidth: 150)

            VStack(alignment: .leading, spacing: 4) {
                Text(s.mesTitulo)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(s.disponivel >= 0 ? "Disponível para gastar" : "Acima da renda")
                    .font(.footnote)
                Text(s.disponivel.brl)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .widgetAccentable()
                Text("Gasto \(s.gasto.brl) de \(s.renda.brl)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}

// MARK: - Tela de bloqueio e Apple Watch

private struct Circular: View {
    let s: SnapshotFinanceiro

    var body: some View {
        Gauge(value: s.fracaoDisponivel) {
            Image(systemName: "creditcard")
        } currentValueLabel: {
            Text(valorCompacto(s.disponivel))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }
}

private struct Retangular: View {
    let s: SnapshotFinanceiro

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(s.disponivel >= 0 ? "Disponível" : "Acima da renda")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(s.disponivel.brl)
                .font(.headline)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .widgetAccentable()
            Gauge(value: s.fracaoDisponivel) {
                EmptyView()
            }
            .gaugeStyle(.accessoryLinearCapacity)
            Text("Gasto \(valorCompacto(s.gasto)) de \(valorCompacto(s.renda))")
                .font(.caption2)
                .lineLimit(1)
        }
    }
}
