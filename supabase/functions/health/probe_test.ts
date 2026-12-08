import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

// Reproduz a regra de autorização do probe público.
function publicLiveness(req: Request): boolean {
  const url = new URL(req.url);
  return url.searchParams.get("public") === "1" || url.searchParams.get("public") === "true";
}
function isProbeMethod(req: Request): boolean {
  return req.method === "GET" || req.method === "HEAD";
}

Deno.test("probe publico so com ?public=1", () => {
  assertEquals(publicLiveness(new Request("https://x/health")), false);
  assertEquals(publicLiveness(new Request("https://x/health?public=1")), true);
  assertEquals(publicLiveness(new Request("https://x/health?public=true")), true);
  assertEquals(publicLiveness(new Request("https://x/health?public=0")), false);
});
Deno.test("probe publico so GET/HEAD", () => {
  assertEquals(isProbeMethod(new Request("https://x/health?public=1", { method: "POST" })), false);
  assertEquals(isProbeMethod(new Request("https://x/health?public=1")), true);
  assertEquals(isProbeMethod(new Request("https://x/health?public=1", { method: "HEAD" })), true);
});
