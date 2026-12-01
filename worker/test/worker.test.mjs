import assert from "node:assert/strict";
import worker from "../src/index.js";

const store = new Map();
const env = { PIXABAY_KEY: "k", CACHE: { get: async (k) => store.get(k) ?? null, put: async (k, v, o) => { if (k.startsWith("v1:")) assert.equal(o.expirationTtl, 86400); store.set(k, v); } } };
let calls = 0;
globalThis.fetch = async (u) => { calls++; assert.ok(u.includes("key=k") && u.includes("q=sky")); return new Response('{"hits":[]}'); };

const req = (p) => new Request("https://w.dev" + p);
let r = await worker.fetch(req("/search?q=Sky&page=2"), env);
assert.equal(r.headers.get("x-cache"), "MISS");
r = await worker.fetch(req("/search?q=sky&page=2"), env);
assert.equal(r.headers.get("x-cache"), "HIT");
assert.equal(calls, 1);
assert.equal((await worker.fetch(req("/nope"), env)).status, 404);
assert.equal((await worker.fetch(new Request("https://w.dev/search", { method: "POST" }), env)).status, 405);

// ---- AI endpoint ----
const aiReq = (b) => new Request("https://w.dev/ai", { method: "POST", body: JSON.stringify(b) });
const dev = "abcdef0123456789abcd";
let ai = await worker.fetch(aiReq({ tool: "script", input: "x", device: dev }), env);
assert.equal(ai.status, 503); // no key configured
env.ANTHROPIC_KEY = "sk-test";
env.AI_DAILY_LIMIT = "2";
globalThis.fetch = async (u, o) => {
  assert.equal(u, "https://api.anthropic.com/v1/messages");
  assert.equal(JSON.parse(o.body).messages[0].role, "user");
  return new Response(JSON.stringify({ content: [{ type: "text", text: " hello " }] }));
};
assert.equal((await worker.fetch(aiReq({ tool: "nope", input: "x", device: dev }), env)).status, 400);
assert.equal((await worker.fetch(aiReq({ tool: "script", input: "x", device: "short" }), env)).status, 400);
ai = await worker.fetch(aiReq({ tool: "hashtags", input: "rain", device: dev, lang: "hi" }), env);
assert.equal((await ai.json()).text, "hello");
await worker.fetch(aiReq({ tool: "captions", input: "rain", device: dev }), env);
assert.equal((await worker.fetch(aiReq({ tool: "captions", input: "rain", device: dev }), env)).status, 429);
console.log("worker tests passed");
