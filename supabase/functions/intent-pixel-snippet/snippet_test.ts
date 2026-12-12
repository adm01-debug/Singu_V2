import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import { snippetJs } from "./snippet.ts";

Deno.test("snippet nao usa content-type que dispara preflight", () => {
  const js = snippetJs("abc12345", "https://x.supabase.co/functions/v1/intent-tracker");
  assertEquals(js.includes("application/json"), false);
  assertStringIncludes(js, "text/plain;charset=UTF-8");
});

Deno.test("snippet usa sendBeacon com fallback no-cors", () => {
  const js = snippetJs("abc12345", "https://x.supabase.co/functions/v1/intent-tracker");
  assertStringIncludes(js, "navigator.sendBeacon");
  assertStringIncludes(js, 'mode:"no-cors"');
  assertStringIncludes(js, "keepalive:true");
});

Deno.test("snippet mantem a API publica e os gatilhos automaticos", () => {
  const js = snippetJs("abc12345", "https://x.supabase.co/functions/v1/intent-tracker");
  assertStringIncludes(js, "window.SinguIntent={track:s,identify:function(email,company)");
  assertStringIncludes(js, "window.SinguIntent.pageView();");
  assertStringIncludes(js, 's("form_submit"');
  assertStringIncludes(js, 's("pricing_view")');
});

Deno.test("chave e endpoint entram escapados no script", () => {
  const js = snippetJs('ab"cd', "https://x/y");
  assertStringIncludes(js, 'P="ab\\"cd"');
});
