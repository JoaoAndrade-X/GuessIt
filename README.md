# GuessIt — Mais perto sem estourar

Jogo de palpites numéricos *passa e joga* em Flutter. A cada partida, a Gemini API gera
**11 perguntas em uma única chamada**: 10 rodadas e 1 pergunta reservada para desempate.

## Rodar

```bash
flutter pub get

# Com a Gemini API
flutter run --dart-define=GEMINI_API_KEY=SUA_CHAVE

# Sem API (perguntas offline de teste, não gasta cota)
flutter run --dart-define=USE_MOCK_QUESTIONS=true

# Testes da lógica
flutter test
```

A chave é gerada em https://aistudio.google.com/apikey.

### Configurações (`--dart-define`)

| Variável | Padrão | Uso |
|---|---|---|
| `GEMINI_API_KEY` | vazio | Chave da Gemini API |
| `GEMINI_MODEL` | `gemini-flash-latest` | Modelo usado |
| `GEMINI_PROXY_URL` | vazio | Endpoint do seu backend. Se definido, o app não envia chave nenhuma. |
| `USE_MOCK_QUESTIONS` | `false` | Liga o "Modo teste" por padrão |

Dá para guardar tudo num arquivo (`--dart-define-from-file=env.json`) e deixá-lo fora do git.

> ⚠️ **Segurança:** uma chave passada via `--dart-define` fica dentro do binário e pode ser
> extraída. Isso serve para desenvolvimento. Para distribuir o app, use `GEMINI_PROXY_URL`:
> um backend seu que recebe o mesmo corpo do `generateContent`, adiciona a chave no
> servidor e devolve a resposta do Gemini sem alterá-la.

Quando o Gemini responde com erro temporário (5xx, como o 503 de sobrecarga), demora
demais ou devolve JSON ruim, o app tenta de novo sozinho até 3 vezes, esperando mais a cada
vez (cerca de 2s e depois 4s). Se o modelo principal continuar falhando ou ficar sem cota
(429), ele passa para o modelo reserva `gemini-flash-lite-latest`. A tela de carregamento
mostra essas novas tentativas.

Na tela inicial há o interruptor **Modo teste**. Ele já vem ligado quando nenhuma chave
está configurada. Se a API falhar (sem rede, chave inválida, cota esgotada ou JSON
inválido), a tela de erro oferece **Tentar novamente** ou **Jogar com perguntas de teste**.

## Estrutura

```
lib/
  config/app_config.dart          # leitura dos --dart-define
  models/                         # Question, Player, RoundResult, ChampionResult
  logic/scoring.dart              # regra pura: rodada e desempate (testada)
  services/
    question_service.dart         # interface + exceção amigável
    gemini_question_service.dart  # chamada única com responseSchema JSON + parser
    mock_question_service.dart    # perguntas offline
    question_service_factory.dart
    player_storage.dart           # shared_preferences
  state/
    lobby_controller.dart         # jogadores, modo teste
    game_controller.dart          # fases, rotação, bloqueio, placar, desempate
  theme/                          # cores, tipografia, ThemeData
  screens/                        # lobby, partida, placar final
  widgets/                        # pergunta, palpite, bloqueados, ordem, diálogo
  widgets/ui/                     # fundo, cartão glass, botão 3D, confete
  utils/number_format.dart        # inteiros em pt-BR (ponto de milhar)
```

## Regras implementadas

- **Rotação:** na rodada `r` (contando a partir de 0), quem começa é o jogador `r % total`. Os
  outros seguem a ordem da lista do lobby, que pode ser reorganizada arrastando os nomes.
- **Respostas e palpites inteiros:** o prompt instrui o Gemini a reformular perguntas cujo valor real
  seria decimal ("aproximadamente, em centímetros…"). O schema pede `INTEGER` e a chamada traz
  3 perguntas de reserva; itens com resposta decimal são descartados. O campo de palpite aceita
  só inteiros (`1500` ou `1.500`).
- **Números bloqueados:** um número já escolhido na rodada não pode ser repetido. A comparação
  é numérica, então `1500` e `1.500` contam como o mesmo número.
- **Pontuação:** só valem palpites `<= resposta`. Ganha +1 quem tiver a menor diferença.
  Empatados nesse melhor palpite ganham todos +1. Se todos estourarem, ninguém pontua.
  Quem pontua na rodada `r` (de 1 a 10) fica com `ultimaRodadaPontuada = r`.
- **Desempate:** se houver empate na liderança, a 11ª pergunta é jogada só pelos empatados.
  Se ninguém pontuar nela, os critérios seguintes são, nesta ordem:
  1. maior `ultimaRodadaPontuada`;
  2. menor diferença acumulada nas 10 rodadas;
  3. se ainda houver empate, o placar declara **empate técnico**.

## Visual

Tema escuro "festa": fundo em gradiente com luzes animadas, cartões translúcidos, botões 3D
que afundam ao toque (com vibração leve), avatares de bichinhos com cor fixa por jogador,
confete nas vitórias e um pódio no placar final. O tema e os componentes ficam em
`lib/theme/` e `lib/widgets/ui/`.

As fontes [Fredoka](https://fonts.google.com/specimen/Fredoka) e
[Nunito](https://fonts.google.com/specimen/Nunito) (SIL Open Font License) vão embutidas em
`assets/fonts/`, então funcionam offline.

## Ícone

A fonte do ícone é `assets/icon/icon.png` (1024×1024, quadrado, sem transparência). Para
trocá-lo, substitua esse arquivo e rode `dart run flutter_launcher_icons`. A configuração
fica no `pubspec.yaml`. No Android 8+ o ícone é adaptativo: o desenho recebe 16% de margem
sobre o fundo `#22104F`, para não ser cortado por máscaras redondas.
