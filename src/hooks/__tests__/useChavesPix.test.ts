import { describe, expect, it, vi } from 'vitest';

vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: vi.fn(), storage: { from: vi.fn() } } }));

import { mensagemDeErroPix, motivoParaNaoValidar, type ChavePix } from '@/hooks/useChavesPix';

const base: ChavePix = {
  id: 'k1',
  company_id: 'c1',
  pix_tipo: 'email',
  pix_chave: 'pix@fornecedor.example',
  pix_favorecido: null,
  status: 'em_validacao',
  titular_documento: '12345678000195',
  created_at: '2026-12-06T10:00:00Z',
  created_by: 'compras-1',
  liberada_em: '2026-12-07T10:00:00Z',
  gravacao_url: 'https://meet.example/g',
  gravacao_arquivo: null,
  gravacao_plataforma: 'google_meet',
  gravacao_realizada_em: '2026-12-06T11:00:00Z',
  gravacao_registrada_por: 'compras-2',
  validada_por: null,
  validada_em: null,
  bloqueada_em: null,
  motivo_bloqueio: null,
};

describe('motivoParaNaoValidar', () => {
  const depois = new Date('2026-12-07T10:01:00Z');

  it('libera o Financeiro depois das 24 h com a gravação registrada', () => {
    expect(motivoParaNaoValidar(base, 'financeiro-1', depois)).toBeNull();
  });

  it('segura sem gravação', () => {
    expect(motivoParaNaoValidar({ ...base, status: 'cadastrada' }, 'financeiro-1', depois)).toMatch(/gravação/);
  });

  it('segura antes das 24 h', () => {
    expect(motivoParaNaoValidar(base, 'financeiro-1', new Date('2026-12-07T09:59:00Z'))).toMatch(/24 h/);
  });

  it('não deixa quem cadastrou nem quem registrou a gravação validar', () => {
    expect(motivoParaNaoValidar(base, 'compras-1', depois)).toMatch(/não pode validá-la/);
    expect(motivoParaNaoValidar(base, 'compras-2', depois)).toMatch(/não pode validá-la/);
  });
});

describe('mensagemDeErroPix', () => {
  it('mostra o motivo da regra devolvido pelo banco', () => {
    const erro = { code: '55000', message: 'chave em espera de 24 h: pode ser validada a partir de amanhã' };
    expect(mensagemDeErroPix(erro)).toBe(erro.message);
  });

  it('não expõe erro técnico desconhecido', () => {
    expect(mensagemDeErroPix({ code: 'XX000', message: 'falha interna em supabase.co' })).not.toMatch(/supabase/);
  });
});
