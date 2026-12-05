# UT61 Viewer

[English](README.md) · [Español](README.es.md) · **Português (Brasil)**

App nativo para macOS que mostra em tempo real as leituras de um multímetro **UNI-T UT61B+ / UT61D+ / UT61E+** conectado pelo cabo USB.

O software oficial da UNI-T só funciona no Windows. O UT61 Viewer oferece a quem usa Mac uma visualização clara e ao vivo do multímetro, com gráfico, estatísticas e exportação para CSV.

![Captura de tela do UT61 Viewer](docs/screenshot.png)

▶️ [Assista ao vídeo promocional de 30 segundos (narração em espanhol)](https://github.com/MayDayCaio/ut61-viewer/releases/download/v1.0.0/UT61-Viewer-promo-es.mp4)

## Recursos

- Valor em destaque com o modo de medição e a unidade
- Mínimo, máximo, média e número de amostras
- Gráfico ao vivo dos últimos 120 segundos
- **Hold** (barra de espaço) congela a leitura
- Modo **relativo** (⌘D): mostra a diferença em relação a um valor de referência, como a tecla REL do multímetro
- Menu **Multímetro** com todas as ações e seus atalhos: Redefinir estatísticas (⌘R), Minijanela (⇧⌘M), Exportar CSV (⌘S) e Exportar imagem do gráfico (⌘E)
- Exporte as leituras em CSV ou o gráfico como imagem PNG
- Status da conexão: cabo desconectado, cabo em uso por outro app, saída USB desligada no multímetro ou cabo sem resposta
- Continua lendo mesmo com a janela oculta ou em outra mesa
- Ajustes (⌘,): idioma, histórico do gráfico, taxa de leitura, janela sempre no topo e leitura na barra de menus
- Leitura ao vivo na barra de menus, que continua funcionando mesmo com a janela principal fechada
- Minijanela (⇧⌘M): uma leitura pequena e flutuante, sempre no topo e em todas as mesas. Clique duas vezes para abrir a janela principal
- Alarmes: defina um limite inferior e/ou superior e receba um som e uma notificação quando a leitura sair da faixa
- Procura uma versão nova no GitHub uma vez por dia (você pode desligar nos Ajustes), e **Procurar atualizações…** no menu do app
- Rótulos do VoiceOver para a leitura, o status e a minijanela
- Disponível em inglês, espanhol e português do Brasil. Por padrão usa o idioma do macOS, e você pode mudar nos Ajustes

## Hardware compatível

| Item | Status |
|------|--------|
| UNI-T UT61B+ | Testado |
| UNI-T UT61D+ / UT61E+ | Mesmo protocolo, ainda não testado |
| Cabo USB com chip WCH CH9329 (`1a86:e429`) | Testado |
| Cabo USB com chip Silicon Labs CP2110 (`10c4:ea80`) | Ainda não suportado |

Para descobrir qual cabo você tem, rode `system_profiler SPUSBDataType` e procure por `WCH UART TO KB-MS` (CH9329) ou `CP2110`.

## Requisitos

- macOS 14 Sonoma ou posterior
- Xcode com Swift 6 (apenas para compilar a partir do código-fonte)

## Instalação

1. Baixe o `UT61-Viewer-vX.Y.Z.dmg` mais recente em [Releases](https://github.com/MayDayCaio/ut61-viewer/releases/latest).
2. Abra a imagem de disco e arraste o **UT61 Viewer** para **Aplicativos**.
3. Abra o app. Na primeira vez, o macOS avisa que não consegue verificar o desenvolvedor, porque o app não é notarizado pela Apple. Vá em **Ajustes do Sistema → Privacidade e Segurança**, role até o final e clique em **Abrir Mesmo Assim**.

O app é um binário universal e roda em Macs com Apple silicon e com Intel.

## Compilar a partir do código-fonte

```sh
git clone https://github.com/MayDayCaio/ut61-viewer.git
cd ut61-viewer
./build-app.sh
open "UT61 Viewer.app"
```

Rode os testes com `swift test`. Para gerar a imagem de disco, rode `scripts/make-dmg.sh` depois de `./build-app.sh`.

## Publicando uma versão

Envie uma tag, por exemplo `v1.0.0`. O workflow de release roda os testes, compila o app e publica o `.dmg` no GitHub Releases.

## Uso

1. Conecte o cabo USB ao Mac e encaixe a ponta óptica na parte de trás do multímetro.
2. Ative a saída de dados USB no multímetro. Um indicador aparece no visor. O multímetro desativa a saída ao ser desligado.
3. Abra o UT61 Viewer. O indicador de status fica verde (**Live**) quando as leituras chegam.

## Solução de problemas

| Status | O que fazer |
|--------|-------------|
| Plug in the cable | O Mac não detecta o cabo. Conecte direto, sem hub. |
| Cable in use by another app | Só um programa pode usar o cabo por vez. Feche o outro. |
| Turn on USB on the meter | O cabo funciona, mas o multímetro não responde. Ative a saída USB e confira se a ponta óptica está bem encaixada. |
| Cable not responding — replug it | O chip do cabo travou. Desconecte, espere alguns segundos e conecte de novo. |

## Protocolo

O cabo UT61+ com chip WCH CH9329 aparece como um dispositivo HID definido pelo fabricante (usage page `0xFFA0`), com relatórios de entrada, saída e feature de 64 bytes e sem report IDs. Não é uma porta serial, então não aparece em `/dev/cu.*`.

**Requisição.** Envie um relatório de saída de 64 bytes: o primeiro byte é o tamanho dos dados, seguido dos dados e preenchimento com zeros.

```
06 AB CD 03 5E 01 D9 00 00 … (64 bytes)
```

**Resposta.** O multímetro responde com um relatório de entrada de 64 bytes:

| Byte | Significado | Exemplo (24.04 V DC) |
|------|-------------|----------------------|
| 0 | Tamanho dos dados | `13` |
| 1–2 | Cabeçalho | `AB CD` |
| 3 | Tamanho do quadro | `10` |
| 4 | Modo | `02` (V DC) |
| 5 | Faixa, como dígito ASCII | `31` (`'1'`) |
| 6–12 | Texto do visor, ASCII | `20 20 32 34 2E 30 34` (`"  24.04"`) |
| 13+ | Flags e checksum | — |

Códigos de modo: `0` V AC, `1` mV AC, `2` V DC, `3` mV DC, `4` Hz, `5` ciclo de trabalho %, `6` Ω, `7` continuidade, `8` diodo, `9` capacitância, `10` °C, `11` °F, `12` µA DC, `13` µA AC, `14` mA DC, `15` mA AC, `16` A DC, `17` A AC, `18` hFE, `19` fase (live), `20` NCV, `21` V LoZ.

Os prefixos de unidade para resistência, capacitância e frequência são deduzidos do código de faixa e ainda não foram verificados com um multímetro real. Correções são bem-vindas.

## Privacidade

O app só se comunica com o multímetro por USB. A única requisição de rede é a busca de atualizações, que pergunta ao `api.github.com` pela versão mais recente deste projeto. Não envia nada sobre você nem sobre suas leituras, e você pode desligá-la nos Ajustes.

## Contribuindo

Veja o [CONTRIBUTING.md](CONTRIBUTING.md) e o [registro de mudanças](CHANGELOG.md).

Issues e pull requests são bem-vindos, principalmente para:

- Testar com um UT61D+ ou UT61E+
- Adicionar suporte ao cabo CP2110
- Verificar os prefixos de unidade de cada faixa

## Licença

[MIT](LICENSE)

## Aviso

Este é um projeto de código aberto independente. Não é afiliado, endossado nem patrocinado pela UNI-T (Uni-Trend Technology). UNI-T e UT61 são marcas de seus respectivos proprietários e são usadas aqui apenas para descrever o hardware compatível.
