# Meu Caixa (iPhone)

App nativo em SwiftUI para organizar finanças: visão geral do mês, cartões e faturas, compras parceladas, assinaturas e financiamentos.

**Visual:** na tela inicial, um limão e um medidor em meio círculo mostram quanto da renda do mês já foi gasto; embaixo, um card arredondado mostra o gasto e quanto vai sobrar. Nas outras telas o limão muda de cor (cartões azul, parceladas laranja, assinaturas roxo, financiamentos verde). Ao cadastrar um gasto você escolhe se foi **no cartão** ou **sem cartão** (Pix, débito, dinheiro, boleto). Gastos sem cartão entram direto no mês em que foram feitos.

## Onde os dados ficam salvos

Só no seu iPhone, no arquivo `MeuCaixa.json` dentro da pasta do app.

- Abra o app **Arquivos** > **No meu iPhone** > **Meu Caixa** para ver o arquivo.
- Em **Início > ••• > Exportar backup** você envia uma cópia para o iCloud Drive, AirDrop ou Mensagens.
- Em **Início > ••• > Importar backup** você restaura uma cópia.
- Nada vai para a internet nem para servidor nenhum.

Se o iOS apagar o app (ou o sideload expirar e você desinstalar), os dados vão junto. Exporte um backup de vez em quando.

## Gerar o .ipa pelo GitHub

1. Crie um repositório no GitHub e envie todo o conteúdo desta pasta (inclusive a pasta oculta `.github`).
2. Abra a aba **Actions**. O fluxo **Gerar IPA** roda sozinho a cada push na branch `main` (ou use **Run workflow**).
3. Quando terminar (uns 5 a 8 minutos), abra a execução e baixe o artefato **MeuCaixa-ipa**. Dentro do zip está o `MeuCaixa.ipa`, sem assinatura.

Se a compilação falhar, abra o log do passo **Compilar** e mande o erro para o Claude corrigir.

## Instalar por sideload

Use AltStore ou Sideloadly com seu Apple ID. Eles assinam o `.ipa` na hora de instalar.

- Com Apple ID gratuito, a assinatura vale 7 dias. O AltStore renova sozinho se o computador estiver na mesma rede. Reinstalar por cima, com o mesmo Bundle ID, mantém os dados.
- O Bundle ID padrão é `com.pedro.meucaixa`. Para mudar, edite `project.yml` (`PRODUCT_BUNDLE_IDENTIFIER`) antes de gerar.

## Como as contas são feitas

- **Fatura:** a compra feita depois do dia de fechamento entra na fatura seguinte. Parcelas e assinaturas no cartão seguem a mesma regra.
- **Total do mês:** faturas que vencem no mês + assinaturas fora do cartão + parcelas de financiamentos.
- **Financiamento:** o saldo é a soma das parcelas que faltam. O saldo devedor real vem do banco.
