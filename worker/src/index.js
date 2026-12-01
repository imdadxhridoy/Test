// Proxies GET /search?q=&category=&page= to Pixabay's video API.
// Holds the API key server-side and caches every response in KV for 24h.
const TTL_SECONDS = 24 * 60 * 60;
const CATEGORIES = new Set(["backgrounds","fashion","nature","science","education","feelings","health","people","religion","places","animals","industry","computer","food","sports","transportation","travel","buildings","business","music"]);

const json = (body, status = 200, extra = {}) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", "access-control-allow-origin": "*", ...extra },
  });

export function buildCacheKey(url) {
  const q = (url.searchParams.get("q") || "").trim().toLowerCase().slice(0, 100);
  const category = (url.searchParams.get("category") || "").toLowerCase();
  const page = Math.max(1, parseInt(url.searchParams.get("page") || "1", 10) || 1);
  const orderRaw = url.searchParams.get("order") || "";
  const order = orderRaw === "popular" || orderRaw === "latest" ? orderRaw : "";
  const cat = CATEGORIES.has(category) ? category : "";
  return { q, category: cat, order, page, key: `v1:${q}|${cat}|${order}|${page}` };
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") {
      return new Response(null, { headers: { "access-control-allow-origin": "*", "access-control-allow-methods": "GET,POST", "access-control-allow-headers": "content-type" } });
    }
    if (url.pathname === "/ai") return handleAi(request, env);
    if (request.method !== "GET") return json({ error: "method_not_allowed" }, 405);
    if (url.pathname !== "/search") return json({ error: "not_found" }, 404);

    const { q, category, order, page, key } = buildCacheKey(url);
    const cached = await env.CACHE.get(key);
    if (cached) return new Response(cached, { headers: { "content-type": "application/json", "access-control-allow-origin": "*", "x-cache": "HIT" } });

    const api = new URL("https://pixabay.com/api/videos/");
    api.searchParams.set("key", env.PIXABAY_KEY);
    api.searchParams.set("per_page", "20");
    api.searchParams.set("page", String(page));
    api.searchParams.set("safesearch", "true");
    if (q) api.searchParams.set("q", q);
    if (category) api.searchParams.set("category", category);
    if (order) api.searchParams.set("order", order);

    const res = await fetch(api.toString());
    if (!res.ok) return json({ error: "upstream_error", status: res.status }, 502);
    const body = await res.text();
    await env.CACHE.put(key, body, { expirationTtl: TTL_SECONDS });
    return new Response(body, { headers: { "content-type": "application/json", "access-control-allow-origin": "*", "x-cache": "MISS" } });
  },
};

// ---------- AI text tools (script / hashtags / translate / captions) ----------
const AI_SYSTEM = {
  script: "You write short, punchy video scripts for social media creators. Output only the script: a hook line, 3-5 short beats, and a call to action. Plain text, no markdown headings.",
  hashtags: "You suggest hashtags for short videos. Output 15 relevant hashtags in one line, separated by spaces, each starting with #. Mix broad and niche tags. No other text.",
  translate: "You are a translator. Translate the user's text into the requested language. Output only the translation.",
  captions: "You write short video captions. Output 5 distinct caption options, one per line, each under 80 characters, with at most one emoji each. No numbering, no other text.",
};
const LANG_NAMES = { en: "English", hi: "Hindi", bn: "Bangla (Bengali)", es: "Spanish", ar: "Arabic", pt: "Portuguese", id: "Indonesian", fr: "French", de: "German" };

export async function handleAi(request, env) {
  if (request.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  if (!env.ANTHROPIC_KEY) return json({ error: "ai_not_configured" }, 503);
  let body;
  try { body = await request.json(); } catch { return json({ error: "bad_json" }, 400); }
  const tool = String(body.tool || "");
  const input = String(body.input || "").trim().slice(0, 1000);
  const device = String(body.device || "");
  const lang = LANG_NAMES[String(body.lang || "en")] || "English";
  if (!AI_SYSTEM[tool]) return json({ error: "bad_tool" }, 400);
  if (!input) return json({ error: "empty_input" }, 400);
  if (!/^[A-Za-z0-9-]{16,64}$/.test(device)) return json({ error: "bad_device" }, 400);

  // Cost protection: per-device and global daily caps.
  const day = new Date().toISOString().slice(0, 10);
  const perDevice = parseInt(env.AI_DAILY_LIMIT || "10", 10);
  const globalCap = parseInt(env.AI_GLOBAL_DAILY_LIMIT || "3000", 10);
  const dKey = `rl:${device}:${day}`, gKey = `rl:all:${day}`;
  const used = parseInt((await env.CACHE.get(dKey)) || "0", 10);
  const total = parseInt((await env.CACHE.get(gKey)) || "0", 10);
  if (used >= perDevice) return json({ error: "daily_limit", limit: perDevice }, 429);
  if (total >= globalCap) return json({ error: "busy" }, 429);

  const instruction = tool === "translate" ? `Translate into ${lang}:\n\n${input}` : `${input}\n\nWrite the output in ${lang}.`;
  const res = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: { "content-type": "application/json", "x-api-key": env.ANTHROPIC_KEY, "anthropic-version": "2023-06-01" },
    body: JSON.stringify({
      model: env.AI_MODEL || "claude-haiku-5-5",
      max_tokens: 700,
      system: AI_SYSTEM[tool],
      messages: [{ role: "user", content: instruction }],
    }),
  });
  if (!res.ok) return json({ error: "upstream_error", status: res.status }, 502);
  const data = await res.json();
  const text = (data.content || []).filter((b) => b.type === "text").map((b) => b.text).join("").trim();
  await env.CACHE.put(dKey, String(used + 1), { expirationTtl: 172800 });
  await env.CACHE.put(gKey, String(total + 1), { expirationTtl: 172800 });
  return json({ text, remaining: Math.max(0, perDevice - used - 1) });
}
