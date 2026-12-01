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
      return new Response(null, { headers: { "access-control-allow-origin": "*", "access-control-allow-methods": "GET", "access-control-allow-headers": "content-type" } });
    }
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

