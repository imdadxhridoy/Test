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

console.log("worker tests passed");
