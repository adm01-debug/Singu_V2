import { assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { filtroDepoisDoCursor, mapearMensagens, type ZappContato, type ZappMensagem } from './mapear.ts';
import { lerRespostaTriagem } from './triagem.ts';

const base: ZappMensagem = {
  id: '00000000-0000-0000-0000-000000000001', contact_id: 'c1', sender: 'contact', content: 'Olá',
  caption: null, message_type: 'text', created_at: '2026-12-06T10:00:00.123456+00:00', sender_display_name: null,
};
const contatos = new Map<string, ZappContato>([
  ['c1', { id: 'c1', phone: '+55 (11) 98765-4321', name: 'Maria' }],
  ['c2', { id: 'c2', phone: '123', name: 'Curto' }],
]);

Deno.test('cursor vazio lê desde o começo', () => {
  assertEquals(filtroDepoisDoCursor({ last_created_at: null, last_id: null }), null);
});

Deno.test('cursor usa (created_at, id) e encoda o + do fuso para não perder empates', () => {
  assertEquals(
    filtroDepoisDoCursor({ last_created_at: '2026-12-06T10:00:00.5+00:00', last_id: 'abc' }),
    'created_at.gt."2026-12-06T10%3A00%3A00.5%2B00%3A00",and(created_at.eq."2026-12-06T10%3A00%3A00.5%2B00%3A00",id.gt.abc)',
  );
});

Deno.test('mapeia direção, telefone e nome', () => {
  const [recebida, enviada] = mapearMensagens([base, { ...base, id: 'x2', sender: 'agent', sender_display_name: 'Vendedor' }], contatos);
  assertEquals(recebida, {
    zapp_message_id: base.id, phone: '5511987654321', from_me: false, message_type: 'text',
    content: 'Olá', sender_name: 'Maria', sent_at: base.created_at,
  });
  assertEquals(enviada.from_me, true);
  assertEquals(enviada.sender_name, 'Vendedor');
});

Deno.test('descarta sem contato, telefone curto ou sem conteúdo', () => {
  const linhas = mapearMensagens([
    { ...base, contact_id: null },
    { ...base, contact_id: 'c2' },
    { ...base, contact_id: 'desconhecido' },
    { ...base, content: '  ', message_type: 'text' },
  ], contatos);
  assertEquals(linhas.length, 0);
});

Deno.test('mídia sem texto ganha rótulo', () => {
  const [linha] = mapearMensagens([{ ...base, content: null, message_type: 'audio' }], contatos);
  assertEquals(linha.content, '[Áudio]');
});

Deno.test('triagem: lê o papel e descarta valores fora da lista', () => {
  assertEquals(
    lerRespostaTriagem('```json\n{"papeis":["fornecedor","chefe"],"categoria_fornecedor":"gravação","tipo_atuacao":"prestador de serviço","empresa":" Grava Bem ","prova":"faço laser","confianca":"altissima"}\n```'),
    {
      papeis: ['fornecedor'], categoria_fornecedor: 'gravação', tipo_atuacao: 'prestador de serviço',
      empresa: 'Grava Bem', prova: 'faço laser', confianca: 'baixa',
    },
  );
});

Deno.test('triagem: categoria de fornecedor não vaza para cliente', () => {
  const r = lerRespostaTriagem('{"papeis":["cliente"],"categoria_fornecedor":"revenda","tipo_atuacao":"fabricante","confianca":"alta"}');
  assertEquals([r?.categoria_fornecedor, r?.tipo_atuacao, r?.confianca], ['', '', 'alta']);
});

Deno.test('triagem: resposta fora do formato conta como falha', () => {
  for (const ruim of ['não sei', '[]', '{"papeis":"cliente"}', '{"papeis":["chefe"]}', null]) {
    assertEquals(lerRespostaTriagem(ruim), null);
  }
});
