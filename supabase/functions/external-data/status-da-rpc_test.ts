import { assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { statusDaRpc } from './tables.ts';

Deno.test('chamada errada responde 400; falha do banco continua 502', () => {
  assertEquals(statusDaRpc({ code: 'PGRST202' }), 400);
  assertEquals(statusDaRpc({ code: '42883' }), 400);
  assertEquals(statusDaRpc({ code: '57014' }), 502);
  assertEquals(statusDaRpc({}), 502);
});
