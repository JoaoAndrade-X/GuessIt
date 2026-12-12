# GuessIt — Mais perto sem estourar

Jogo de palpites numéricos *passa e joga* em Flutter. A cada partida, uma IA (Groq, gratuita)
gera **11 perguntas em uma única chamada**: 10 rodadas e 1 pergunta reservada para desempate.

## Rodar

1. Crie uma chave gratuita em https://console.groq.com/keys.
2. Crie um `env.json` na raiz do projeto (já está no `.gitignore`):
   ```json
   { "GROQ_API_KEY": "gsk_..." }
   ```
3. Rode:
   ```bash
   flutter pub get
   flutter run --dart-define-from-file=env.json

   # APK com a chave
   flutter build apk --release --dart-define-from-file=env.json

   # Sem API (perguntas offline de teste)
   flutter run --dart-define=USE_MOCK_QUESTIONS=true

   # Testes
   flutter test
   ```

O ▶️ do Android Studio já passa `--dart-define-from-file=env.json`, pela configuração
`main.dart` em `.idea/runConfigurations/`.

### Configurações (`env.json` ou `--dart-define`)

| Variável | Padrão | Uso |
|---|---|---|
| `API_URL` | vazio | Backend de produção. Tem prioridade sobre a chave. |
| `GROQ_API_KEY` | vazio | Chave da Groq, só para desenvolvimento |
| `GROQ_MODEL` | `openai/gpt-oss-120b` | Modelo da Groq |
| `USE_MOCK_QUESTIONS` | `false` | Liga o "Modo teste" por padrão |

> ⚠️ **Segurança:** uma chave passada via `--dart-define` fica dentro do binário e pode ser
> extraída. Serve para jogar entre amigos, mas não publique o APK em lugar público.

Quando a IA responde com erro temporário (5xx, limite por minuto, JSON ruim) ou demora
demais, o app tenta de novo sozinho até 4 vezes, esperando mais a cada vez (cerca de 2s,
4s e 8s, ou o tempo que a Groq pedir). A tela de carregamento mostra essas novas tentativas.

Para as partidas não se repetirem, cada pergunta recebe um subtema e um tipo de número
sorteados de uma lista grande. As últimas 120 perguntas ficam salvas no aparelho: as 50
mais recentes vão no pedido como "não repita", e qualquer pergunta que volte repetida
mesmo assim é descartada, assim como perguntas que trazem a resposta no enunciado.

Na tela inicial há o interruptor **Modo teste**. Ele já vem ligado quando nenhuma chave
está configurada. Se a API falhar (sem rede, chave inválida, cota esgotada ou JSON
inválido), a tela de erro oferece **Tentar novamente** ou **Jogar com perguntas de teste**.

## Produção (Google Play)

O app publicado **não leva chave nenhuma**: ele chama o backend em [`backend/`](backend/README.md)
(Cloudflare Worker, grátis), que guarda a chave da Groq, limita abusos e serve a política
de privacidade.

1. Faça o deploy do backend (veja `backend/README.md`) e anote a URL.
2. Crie `env.prod.json` na raiz, só com a URL:
   ```json
   { "API_URL": "https://guessit-api.SUA-CONTA.workers.dev" }
   ```
3. Aumente a versão em `pubspec.yaml` a cada envio (`1.0.0+1` → `1.0.1+2`; o número
   depois do `+` precisa sempre subir).
4. Gere o bundle:
   ```bash
   flutter build appbundle --release --dart-define-from-file=env.prod.json
   ```
   O arquivo sai em `build/app/outputs/bundle/release/app-release.aab`.

**Assinatura:** `android/upload-keystore.jks` + `android/key.properties` (senha gerada
aleatoriamente). Os dois ficam fora do git. **Faça backup** num lugar seguro, como um
gerenciador de senhas: toda atualização do app precisa ser assinada com eles. Com o *Play App
Signing* (padrão), a Google consegue trocar a chave de upload se ela for perdida, mas isso
leva alguns dias.

**Política de privacidade:** `https://guessit-api.SUA-CONTA.workers.dev/privacidade`.

**Conteúdo gerado por IA:** a revelação de cada rodada mostra o aviso "Pergunta gerada por
IA" e o botão **Reportar**, como exige a política da Play. As denúncias aparecem nos logs
do Worker.

## Estrutura

```
lib/
  config/app_config.dart          # leitura dos --dart-define
  models/                         # Question, Player, RoundResult, ChampionResult
  logic/scoring.dart              # regra pura: rodada e desempate (testada)
  services/
    question_service.dart         # interface + exceção amigável
    question_prompt.dart          # prompt (temas, histórico) + validação do JSON
    groq_question_service.dart    # chamada única (backend ou Groq direto) + novas tentativas
    report_service.dart           # denúncia de pergunta
    question_history.dart         # perguntas recentes (não repetir)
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
- **Respostas e palpites inteiros:** o prompt instrui a IA a reformular perguntas cujo valor real
  seria decimal ("aproximadamente, em centímetros…"). A chamada traz
  5 perguntas de reserva; itens com resposta decimal são descartados. O campo de palpite aceita
  só inteiros (`1500` ou `1.500`).
- **Números bloqueados:** um número já escolhido na rodada não pode ser repetido. A comparação
  é numérica, então `1500` e `1.500` contam como o mesmo número.
- **Pontuação:** só valem palpites `<= resposta`. Para respostas a partir de 100, o palpite
  também precisa ser pelo menos 80% da resposta, arredondado para cima (resposta 5000 →
  vale de 4000 a 5000; resposta 104 → de 84 a 104). Ganha +1 quem tiver a menor diferença.
  Empatados nesse melhor palpite ganham todos +1. Se nenhum palpite valer, ninguém pontua.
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
