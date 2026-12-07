# GuessIt API (Cloudflare Worker)

Guarda a chave da Groq fora do app e repassa os pedidos de perguntas.

| Rota | O que faz |
|---|---|
| `POST /questions` | Repassa o pedido do app à Groq (modelo e limites fixados aqui) |
| `POST /report` | Recebe denúncias de perguntas (aparecem nos Logs do Worker) |
| `GET /privacidade` | Política de privacidade (URL para a Play Store) |

Proteções: até 6 partidas por minuto por IP, e só aceita o prompt do jogo.

## Deploy (plano gratuito da Cloudflare)

```bash
cd backend
npx wrangler login                      # abre o navegador para entrar/criar conta
npx wrangler secret put GROQ_API_KEY    # cole a chave da Groq quando pedir
npx wrangler deploy                     # mostra a URL: https://guessit-api.<conta>.workers.dev
```

Para pôr um e-mail de contato na política de privacidade, preencha `CONTACT_EMAIL` em
`wrangler.toml` e rode `npx wrangler deploy` de novo.

## Rodar localmente

Crie `backend/.dev.vars` com `GROQ_API_KEY=...` (já está no `.gitignore`) e rode
`npx wrangler dev`.

## Ver denúncias

Painel da Cloudflare → Workers & Pages → guessit-api → Logs, e filtre por `REPORT`.
Ou, no terminal, `npx wrangler tail`.
