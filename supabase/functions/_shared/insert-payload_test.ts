import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { bestEffortWrite } from "./best-effort-write.ts";

// F/S1: gravação auxiliar (view, log, métrica) nunca pode derrubar a resposta principal.
Deno.test('bestEffortWrite nao lanca quando a escrita devolve error', async () => {
  const rotulos: string[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => { rotulos.push(String(args[0])); };
  try {
    await bestEffortWrite(Promise.resolve({ error: new Error('coluna ausente') }), 'document_views insert error:');
  } finally {
    console.error = original;
  }
  assertEquals(rotulos, ['document_views insert error:']);
});

Deno.test('bestEffortWrite nao lanca quando a escrita rejeita a promessa', async () => {
  const rotulos: string[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => { rotulos.push(String(args[0])); };
  try {
    await bestEffortWrite(Promise.reject(new Error('TypeError: cannot read property')), 'best effort falhou:');
  } finally {
    console.error = original;
  }
  assertEquals(rotulos, ['best effort falhou:']);
});

Deno.test('bestEffortWrite nao registra nada quando a escrita da certo', async () => {
  const rotulos: string[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => { rotulos.push(String(args[0])); };
  try {
    await bestEffortWrite(Promise.resolve({ error: null }), 'document_views insert error:');
  } finally {
    console.error = original;
  }
  assertEquals(rotulos, []);
});

Deno.test('bestEffortWrite propaga rejeicao apenas se o proprio console falhar', async () => {
  // Guarda de borda: o helper engole qualquer falha da escrita, nao a do log.
  const original = console.error;
  console.error = () => { throw new Error('log quebrado'); };
  try {
    await assertRejects(
      () => bestEffortWrite(Promise.resolve({ error: new Error('x') }), 'rotulo'),
      Error,
      'log quebrado',
    );
  } finally {
    console.error = original;
  }
});