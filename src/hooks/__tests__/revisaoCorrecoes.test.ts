import { describe, expect, it } from 'vitest';
import { paraIso, validarItem } from '../useCompanyAgenda';
import { estaAtrasada } from '../useSalesTasks';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { RELATORIOS_CURADOS, montarArgs } from '@/domain/relatoriosCatalogo';

describe('correções da revisão adversarial', () => {
  it('data de agenda vai como meio-dia local, nunca meia-noite UTC', () => {
    const d = new Date(paraIso('2026-12-10'));
    expect(d.getFullYear()).toBe(2026);
    expect(d.getMonth()).toBe(11);
    expect(d.getDate()).toBe(10); // o mesmo dia no fuso local
    expect(d.getHours()).toBe(12);
  });

  it('tarefa só está atrasada a partir do dia seguinte ao prazo', () => {
    const t = { due_date: new Date(2026, 11, 9, 12, 0, 0).toISOString(), status: 'pending' } as Parameters<typeof estaAtrasada>[0];
    expect(estaAtrasada(t, new Date(2026, 11, 9, 18, 30))).toBe(false);
    expect(estaAtrasada(t, new Date(2026, 11, 10, 0, 1))).toBe(true);
    expect(estaAtrasada({ ...t, status: 'completed' }, new Date(2026, 11, 20))).toBe(false);
  });

  it('item do negócio: limites e preço no formato monetário', () => {
    expect(validarItem('p1', { quantidade: '3000000000', preco: '', desconto: '' })).toMatch(/1\.000\.000/);
    expect(validarItem('p1', { quantidade: '1', preco: 'Infinity', desconto: '' })).toMatch(/Preço/);
    expect(validarItem('p1', { quantidade: '1', preco: '1e999', desconto: '' })).toMatch(/Preço/);
    expect(validarItem('p1', { quantidade: '1', preco: '0x10', desconto: '' })).toMatch(/Preço/);
    expect(validarItem('p1', { quantidade: '2', preco: '1250,90', desconto: '10' })).toBeNull();
  });

  it('relatório de interações inclui o último dia do período', () => {
    const rel = RELATORIOS_CURADOS.find((r) => r.rpc === 'get_interactions_report')!;
    const args = montarArgs(rel.params, { p_start_date: '2026-12-01', p_end_date: '2026-12-09' });
    const fim = new Date(args.p_end_date as string);
    expect(fim.getDate()).toBe(9);
    expect(fim.getHours()).toBe(23);
  });

  it('catálogo de leitura não contém função que grava (get_best_closing_moment)', () => {
    expect(RELATORIOS_CURADOS.some((r) => r.rpc === 'get_best_closing_moment')).toBe(false);
  });

  it('ErroDeRegra preserva a mensagem em português', () => {
    const e = new ErroDeRegra('Informe o motivo');
    expect(e).toBeInstanceOf(Error);
    expect(e.message).toBe('Informe o motivo');
  });
});
