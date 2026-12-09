import { describe, expect, it } from 'vitest';
import { statusPermitidos, validarItem, validarMudancaNegocio, validarNovaData, validarReagendamentoVisita } from '../useCompanyAgenda';

const HOJE = '2026-12-09';

describe('agenda da empresa', () => {
  it('reagendar exige data de hoje em diante', () => {
    expect(validarNovaData('', HOJE)).toMatch(/Informe/);
    expect(validarNovaData('2026-12-01', HOJE)).toMatch(/hoje ou depois/);
    expect(validarNovaData(HOJE, HOJE)).toBeNull();
  });
  it('visita exige motivo do reagendamento', () => {
    expect(validarReagendamentoVisita('2026-12-20', ' ', HOJE)).toMatch(/motivo/);
    expect(validarReagendamentoVisita('2026-12-20', 'cliente viajou', HOJE)).toBeNull();
  });
  it('negócio aberto fecha; fechado só reabre', () => {
    expect(statusPermitidos('aberto')).toEqual(['ganho', 'perdido']);
    expect(statusPermitidos(null)).toEqual(['ganho', 'perdido']);
    expect(statusPermitidos('ganho')).toEqual(['aberto']);
    expect(statusPermitidos('perdido')).toEqual(['aberto']);
  });
  it('perda exige motivo', () => {
    expect(validarMudancaNegocio('perdido', '')).toMatch(/motivo/);
    expect(validarMudancaNegocio('perdido', 'preço')).toBeNull();
    expect(validarMudancaNegocio('ganho', '')).toBeNull();
  });
  it('item do negócio: produto, quantidade, preço e desconto', () => {
    const ok = { quantidade: '2', preco: '', desconto: '' };
    expect(validarItem('', ok)).toMatch(/produto/);
    expect(validarItem('p', { ...ok, quantidade: '0' })).toMatch(/quantidade/);
    expect(validarItem('p', { ...ok, quantidade: '1,5' })).toMatch(/quantidade/);
    expect(validarItem('p', { ...ok, preco: '-1' })).toMatch(/Preço/);
    expect(validarItem('p', { ...ok, desconto: '120' })).toMatch(/desconto/);
    expect(validarItem('p', { quantidade: '3', preco: '10,5', desconto: '15' })).toBeNull();
  });
});
