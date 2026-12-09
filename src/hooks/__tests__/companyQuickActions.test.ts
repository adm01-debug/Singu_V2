import { describe, expect, it } from 'vitest';
import { normalizarTag, statusExigeConfirmacao, validarAtividade, validarTag } from '../useCompanyQuickActions';

const HOJE = '2026-12-09';
const base = { tipo: 'call' as const, vendedorId: 1, resumo: 'Falei com o comprador', data: '' };

describe('validarAtividade', () => {
  it('exige vendedor', () => expect(validarAtividade({ ...base, vendedorId: null }, HOJE)).toMatch(/vendedor/));
  it('exige resumo mínimo em ligação', () => expect(validarAtividade({ ...base, resumo: ' a ' }, HOJE)).toMatch(/3 caracteres/));
  it('aceita ligação válida sem follow-up', () => expect(validarAtividade(base, HOJE)).toBeNull());
  it('recusa follow-up no passado', () => expect(validarAtividade({ ...base, data: '2026-12-08' }, HOJE)).toMatch(/follow-up/));
  it('aceita follow-up hoje', () => expect(validarAtividade({ ...base, data: HOJE }, HOJE)).toBeNull());
  it('agendar visita exige data e não aceita passado', () => {
    const v = { ...base, tipo: 'schedule_visit' as const, resumo: '' };
    expect(validarAtividade(v, HOJE)).toMatch(/data/);
    expect(validarAtividade({ ...v, data: '2026-01-01' }, HOJE)).toMatch(/hoje ou depois/);
    expect(validarAtividade({ ...v, data: '2026-12-20' }, HOJE)).toBeNull();
  });
  it('limita resumo a 2000', () => expect(validarAtividade({ ...base, resumo: 'x'.repeat(2001) }, HOJE)).toMatch(/2000/));
});

describe('tags e status', () => {
  it('normaliza como o banco', () => expect(normalizarTag('  VIP   Ouro ')).toBe('vip ouro'));
  it('recusa duplicada ignorando caixa', () => expect(validarTag('VIP', ['vip'])).toMatch(/já está/));
  it('recusa curta e longa', () => {
    expect(validarTag('a', [])).toMatch(/2 caracteres/);
    expect(validarTag('x'.repeat(41), [])).toMatch(/40/);
  });
  it('confirma só ao sair de ativo', () => {
    expect(statusExigeConfirmacao('ativo', 'inativo')).toBe(true);
    expect(statusExigeConfirmacao('inativo', 'ativo')).toBe(false);
    expect(statusExigeConfirmacao('inativo', 'inativo')).toBe(false);
  });
});
