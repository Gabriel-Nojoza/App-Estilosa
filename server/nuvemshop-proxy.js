// Proxy entre o app e a API da Nuvemshop.
// Guarda o token de admin no servidor e só expõe leitura de catálogo
// + criação de pedido rascunho (checkout).
//
// Uso (Node 18+, sem dependências):
//   NUVEMSHOP_STORE_ID=123456 NUVEMSHOP_TOKEN=xxxx PORT=3333 node nuvemshop-proxy.js
// Na VPS: pm2 start nuvemshop-proxy.js --name fe-proxy  + nginx com HTTPS.

const http = require('node:http');

const STORE_ID = process.env.NUVEMSHOP_STORE_ID;
const TOKEN = process.env.NUVEMSHOP_TOKEN;
const PORT = Number(process.env.PORT || 3333);
const PREFIX = process.env.PREFIX || '/loja';
const API = `https://api.nuvemshop.com.br/v1/${STORE_ID}`;
const UA = 'FabricaEstilosaApp (contato@fabricaestilosa.com.br)';

if (!STORE_ID || !TOKEN) {
  console.error('Defina NUVEMSHOP_STORE_ID e NUVEMSHOP_TOKEN');
  process.exit(1);
}

// Cache simples em memória para não estourar o rate limit da Nuvemshop.
const cache = new Map();
const TTL_MS = 60_000;

async function nuvem(path, { method = 'GET', body } = {}) {
  const key = method === 'GET' ? path : null;
  const hit = key && cache.get(key);
  if (hit && Date.now() - hit.at < TTL_MS) return hit.res;

  const r = await fetch(API + path, {
    method,
    headers: {
      Authentication: `bearer ${TOKEN}`,
      'User-Agent': UA,
      'Content-Type': 'application/json',
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const res = { status: r.status, body: await r.text() };
  if (key && r.ok) cache.set(key, { at: Date.now(), res });
  return res;
}

const ALLOWED_QUERY = ['category_id', 'q', 'page', 'per_page', 'sort_by', 'published'];

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(typeof body === 'string' ? body : JSON.stringify(body));
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', (c) => {
      data += c;
      if (data.length > 100_000) req.destroy();
    });
    req.on('end', () => {
      try { resolve(JSON.parse(data || '{}')); } catch (e) { reject(e); }
    });
  });
}

http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url, 'http://x');
    if (!url.pathname.startsWith(PREFIX)) return send(res, 404, { error: 'not found' });
    const path = url.pathname.slice(PREFIX.length) || '/';

    if (req.method === 'GET' && path === '/categories') {
      const r = await nuvem('/categories?per_page=200');
      return send(res, r.status, r.body);
    }

    if (req.method === 'GET' && path === '/products') {
      const qs = new URLSearchParams();
      for (const k of ALLOWED_QUERY) {
        if (url.searchParams.has(k)) qs.set(k, url.searchParams.get(k));
      }
      const r = await nuvem(`/products?${qs}`);
      // Nuvemshop devolve 404 quando a página não tem itens: o app espera [].
      if (r.status === 404) return send(res, 200, '[]');
      return send(res, r.status, r.body);
    }

    const m = path.match(/^\/products\/(\d+)$/);
    if (req.method === 'GET' && m) {
      const r = await nuvem(`/products/${m[1]}`);
      return send(res, r.status, r.body);
    }

    if (req.method === 'POST' && path === '/checkout') {
      const b = await readJson(req);
      const products = (b.products || [])
        .filter((p) => Number.isInteger(p.variant_id) && p.quantity > 0 && p.quantity <= 50)
        .map((p) => ({ variant_id: p.variant_id, quantity: p.quantity }));
      if (!products.length || !b.contact_email) return send(res, 400, { error: 'pedido inválido' });

      // Pedido rascunho: a Nuvemshop devolve um checkout_url onde o cliente
      // escolhe frete e paga normalmente. Confira os campos na doc:
      // https://tiendanube.github.io/api-documentation/resources/draft-order
      const r = await nuvem('/draft_orders', {
        method: 'POST',
        body: {
          contact_name: String(b.contact_name || '').slice(0, 80),
          contact_lastname: String(b.contact_lastname || '-').slice(0, 80),
          contact_email: String(b.contact_email).slice(0, 120),
          contact_phone: String(b.contact_phone || '').slice(0, 20),
          note: 'Pedido feito pelo app',
          products,
        },
      });
      if (r.status >= 300) {
        console.error('draft_order falhou', r.status, r.body);
        return send(res, 502, { error: 'falha ao criar pedido' });
      }
      const data = JSON.parse(r.body);
      return send(res, 200, { checkout_url: data.checkout_url });
    }

    send(res, 404, { error: 'not found' });
  } catch (e) {
    console.error(e);
    send(res, 500, { error: 'erro interno' });
  }
}).listen(PORT, () => console.log(`Proxy Nuvemshop em :${PORT}${PREFIX}`));
