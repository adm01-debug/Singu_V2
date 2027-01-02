/**
 * E673: a porta de entrada do Singu com o kit instalado, com requisição assinada de verdade e caixa
 * de entrada de mentira (o banco é provado em tests/rls/barramento_kit_0234.sql).
 */
import { assert, assertEquals } from 'jsr:@std/assert@1';
import { cabecalhosAssinados } from '../_shared/promo-tarefas/assinatura.ts';
import { REGISTRO } from '../_shared/promo-tarefas/contratos.gerado.ts';
import { criarHandlerRecebedor, type CaixaDeEntrada, type ModoContrato } from '../_shared/promo-tarefas/eventos.ts';

const SEGREDO = 'segredo-de-teste-sem-valor-em-producao';
const chaveDe = (sistema: string) => `chave-de-teste-de-${sistema}`;
const SISTEMAS = Object.entries(REGISTRO.sistemas ?? {});
const REMETENTES = Object.fromEntries(SISTEMAS.map(([nome]) => [nome, [chaveDe(nome)]]));

function porta(modoContrato: ModoContrato) {
  const recebidos: string[] = [];
  const caixa: CaixaDeEntrada = {
    receber: (e) => {
      recebidos.push(`${e.tipo}@${e.versao}`);
      return Promise.resolve(true);
    },
  };
  const handler = criarHandlerRecebedor({ segredos: [SEGREDO], remetentes: REMETENTES, caixa, modoContrato, logErro: () => {} });
  const enviar = async (corpo: string, segredo = SEGREDO) => {
    const res = await handler(new Request('http://local/eventos-inbox', {
      method: 'POST',
      headers: await cabecalhosAssinados(segredo, corpo),
      body: corpo,
    }));
    return { status: res.status, corpo: await res.json() };
  };
  return { enviar, handler, recebidos };
}

const evento = (tipo: string, versao: number, origem = 'ensaio') =>
  JSON.stringify({ evento_id: crypto.randomUUID(), tipo, versao, origem, ids: {}, dados: {} });

Deno.test('todo contrato da versão instalada é reconhecido', async () => {
  const { enviar } = porta('exigir');
  const desconhecidos: string[] = [];
  for (const c of REGISTRO.eventos) {
    // o que dá poder a alguém só entra assinado com a chave própria de quem publica
    const dono = c.so_identificado ? SISTEMAS.find(([, repo]) => c.dono.includes(repo))?.[0] : undefined;
    const r = await enviar(evento(c.tipo, c.versao, dono), dono ? chaveDe(dono) : SEGREDO);
    // sem dados o contrato recusa o conteúdo; o que não pode é dizer que não conhece o tipo
    if (r.status !== 200 && r.corpo.erro !== 'contrato_invalido') desconhecidos.push(`${c.tipo}@${c.versao}: ${r.corpo.erro}`);
  }
  assert(REGISTRO.eventos.length > 0);
  assertEquals(desconhecidos, []);
});

Deno.test('aviso que dá poder, assinado com a chave comum, é recusado', async () => {
  const { enviar, recebidos } = porta('off');
  const r = await enviar(evento('acesso.provisionar', 1));
  assertEquals([r.status, r.corpo.erro], [403, 'remetente_nao_identificado']);
  assertEquals(recebidos, []);
});

Deno.test('tipo ou versão sem contrato é recusado com 422 em `exigir` e nada é guardado', async () => {
  const { enviar, recebidos } = porta('exigir');
  for (const [tipo, versao] of [['ensaio.inexistente', 1], ['lead.criado', 99]] as const) {
    const r = await enviar(evento(tipo, versao));
    assertEquals([r.status, r.corpo.erro], [422, 'contrato_nao_registrado']);
  }
  assertEquals(recebidos, []);
});

Deno.test('recusas: sem assinatura, assinatura errada, corpo vazio e envelope incompleto', async () => {
  const { enviar, handler, recebidos } = porta('off');
  const semAssinatura = await handler(new Request('http://local/eventos-inbox', { method: 'POST', body: '{}' }));
  assertEquals([semAssinatura.status, (await semAssinatura.json()).erro], [401, 'sem_assinatura']);
  assertEquals((await enviar(evento('lead.criado', 1), 'outro-segredo')).status, 401);
  assertEquals((await enviar('')).status, 400);
  assertEquals((await enviar('{}')).status, 422);
  assertEquals(recebidos, []);
});
