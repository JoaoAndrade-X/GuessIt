/**
 * Backend do GuessIt (Cloudflare Worker).
 *
 * POST /questions  → repassa o pedido de perguntas para a Groq, com a chave
 *                    guardada aqui (secret GROQ_API_KEY), nunca no app.
 * POST /report     → recebe denúncias de perguntas (ficam nos logs).
 * GET  /privacidade → política de privacidade (URL pedida pela Play Store).
 *
 * Proteções: limite de pedidos por IP, só aceita o prompt do jogo, modelo e
 * tamanho de resposta fixados aqui (não vira uma IA grátis para terceiros).
 */

const GROQ_URL = 'https://api.groq.com/openai/v1/chat/completions';
const PROMPT_MARKER = 'jogo presencial de palpites numéricos';
const MAX_PROMPT_CHARS = 16000;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    try {
      if (url.pathname === '/questions' && request.method === 'POST') {
        return await handleQuestions(request, env);
      }
      if (url.pathname === '/report' && request.method === 'POST') {
        return await handleReport(request, env);
      }
      if (url.pathname === '/privacidade' || url.pathname === '/privacy') {
        return new Response(privacyHtml(env), {
          headers: { 'content-type': 'text/html; charset=utf-8' },
        });
      }
      if (url.pathname === '/') {
        return new Response('GuessIt API ok');
      }
      return json({ error: { message: 'Não encontrado.' } }, 404);
    } catch (e) {
      console.error('erro inesperado', e);
      return json({ error: { message: 'Erro interno.' } }, 500);
    }
  },
};

async function handleQuestions(request, env) {
  const ip = request.headers.get('cf-connecting-ip') ?? 'desconhecido';
  if (env.LIMITER) {
    const { success } = await env.LIMITER.limit({ key: ip });
    if (!success) {
      return json(
        { error: { message: 'Muitas partidas seguidas. Aguarde um minuto.' } },
        429,
        { 'retry-after': '30' },
      );
    }
  }

  let body;
  try {
    body = await request.json();
  } catch {
    return json({ error: { message: 'Pedido inválido.' } }, 400);
  }
  const messages = body?.messages;
  const prompt = messages?.[0]?.content;
  if (
    !Array.isArray(messages) ||
    messages.length !== 1 ||
    typeof prompt !== 'string' ||
    prompt.length > MAX_PROMPT_CHARS ||
    !prompt.includes(PROMPT_MARKER)
  ) {
    return json({ error: { message: 'Pedido inválido.' } }, 400);
  }

  const upstream = await fetch(GROQ_URL, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${env.GROQ_API_KEY}`,
    },
    body: JSON.stringify({
      model: env.GROQ_MODEL,
      messages: [{ role: 'user', content: prompt }],
      temperature: 1.0,
      response_format: { type: 'json_object' },
      max_completion_tokens: 8000,
    }),
  });

  const headers = { 'content-type': 'application/json' };
  const retryAfter = upstream.headers.get('retry-after');
  if (retryAfter) headers['retry-after'] = retryAfter;
  if (upstream.status === 401 || upstream.status === 403) {
    console.error('Groq recusou a chave do servidor');
    return json(
      { error: { message: 'Servidor de perguntas mal configurado.' } },
      502,
    );
  }
  return new Response(upstream.body, { status: upstream.status, headers });
}

async function handleReport(request, env) {
  const ip = request.headers.get('cf-connecting-ip') ?? 'desconhecido';
  if (env.LIMITER) {
    const { success } = await env.LIMITER.limit({ key: `report:${ip}` });
    if (!success) return json({ ok: false }, 429);
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return json({ ok: false }, 400);
  }
  const clip = (v, n) => String(v ?? '').slice(0, n);
  // Fica nos logs do Worker (painel da Cloudflare → Workers → guessit-api → Logs).
  console.log(
    'REPORT',
    JSON.stringify({
      motivo: clip(body.motivo, 60),
      pergunta: clip(body.pergunta, 400),
      resposta: clip(body.resposta, 40),
      unidade: clip(body.unidade, 40),
      comentario: clip(body.comentario, 400),
    }),
  );
  return json({ ok: true });
}

function json(data, status = 200, extra = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json', ...extra },
  });
}

function privacyHtml(env) {
  const contact = env.CONTACT_EMAIL
    ? `<p>Dúvidas: <a href="mailto:${env.CONTACT_EMAIL}">${env.CONTACT_EMAIL}</a></p>`
    : '';
  return `<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>GuessIt — Política de Privacidade</title>
<style>body{font-family:system-ui,sans-serif;max-width:720px;margin:40px auto;padding:0 20px;line-height:1.6;color:#222}h1{font-size:1.6em}</style>
</head><body>
<h1>GuessIt — Política de Privacidade</h1>
<p><em>Última atualização: dezembro de 2026.</em></p>
<p>O GuessIt é um jogo de palpites jogado presencialmente, passando o celular entre os participantes. Não há cadastro, login, anúncios nem rastreamento.</p>
<h2>Dados que ficam só no seu aparelho</h2>
<ul>
<li><strong>Nomes dos jogadores</strong> da última partida, para facilitar a próxima.</li>
<li><strong>Perguntas recentes</strong>, para o jogo não repeti-las.</li>
</ul>
<p>Esses dados nunca saem do aparelho e são apagados ao desinstalar o app ou limpar os dados dele.</p>
<h2>Geração de perguntas</h2>
<p>Para criar as perguntas de cada partida, o app envia ao nosso servidor um pedido com temas sorteados e o texto das perguntas recentes (para evitar repetição). O servidor repassa esse pedido a um serviço de inteligência artificial (Groq). <strong>Nenhum dado pessoal é enviado</strong> — nem os nomes dos jogadores, nem os palpites. O endereço IP é usado apenas momentaneamente para limitar abusos e não é armazenado por nós.</p>
<h2>Denúncia de perguntas</h2>
<p>Se você usar o botão “Reportar pergunta”, enviamos o texto da pergunta, a resposta e o motivo escolhido, sem nenhuma identificação, para revisarmos o conteúdo.</p>
<h2>Crianças</h2>
<p>O app não coleta dados pessoais de nenhum usuário, inclusive de crianças.</p>
<h2>Alterações</h2>
<p>Mudanças nesta política serão publicadas nesta página.</p>
${contact}
</body></html>`;
}
