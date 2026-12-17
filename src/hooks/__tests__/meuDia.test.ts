import { describe, expect, it } from 'vitest';
import { horasParaAdiar, lembreteVencido, paraIsoLocal, validarLembrete, validarReuniao } from '../useMeuDia';
import { inicioDoPeriodo, percentual, validarMeta, validarMetaVendas } from '../useMetasPessoais';

const agora = new Date(2026, 11, 9, 10, 0);

describe('Meu dia — lembretes e reuniões', () => {
  it('data local vira ISO e inválida vira null', () => {
    expect(paraIsoLocal('2026-12-10T09:30')).toBe(new Date(2026, 11, 10, 9, 30).toISOString());
    expect(paraIsoLocal('')).toBeNull();
    expect(paraIsoLocal('10/12/2026')).toBeNull();
  });
  it('lembrete: título, data futura e limites', () => {
    const ok = { titulo: 'Ligar para o cliente', quando: '2026-12-10T09:30', descricao: '' };
    expect(validarLembrete(ok, agora)).toBeNull();
    expect(validarLembrete({ ...ok, titulo: ' ab ' }, agora)).toMatch(/3 caracteres/);
    expect(validarLembrete({ ...ok, quando: '' }, agora)).toMatch(/data e a hora/);
    expect(validarLembrete({ ...ok, quando: '2026-12-08T09:00' }, agora)).toMatch(/futuro/);
    expect(validarLembrete({ ...ok, descricao: 'x'.repeat(1001) }, agora)).toMatch(/1000/);
  });
  it('reunião: empresa, duração de 5 a 480 e data futura', () => {
    const ok = { empresaId: 'e1', titulo: 'Apresentação', inicio: '2026-12-10T14:00', duracao: '45', descricao: '' };
    expect(validarReuniao(ok, agora)).toBeNull();
    expect(validarReuniao({ ...ok, empresaId: '' }, agora)).toMatch(/empresa/);
    expect(validarReuniao({ ...ok, duracao: '4' }, agora)).toMatch(/5 a 480/);
    expect(validarReuniao({ ...ok, duracao: '30.5' }, agora)).toMatch(/5 a 480/);
    expect(validarReuniao({ ...ok, inicio: '2026-12-01T14:00' }, agora)).toMatch(/futuro/);
  });
  it('lembrete vencido compara com agora', () => {
    expect(lembreteVencido(new Date(2026, 11, 9, 9, 0).toISOString(), agora)).toBe(true);
    expect(lembreteVencido(new Date(2026, 11, 9, 11, 0).toISOString(), agora)).toBe(false);
  });
});

describe('Meu dia — metas', () => {
  it('meta pessoal: tipo, período, alvo positivo e inteiro (exceto valor em R$)', () => {
    expect(validarMeta({ tipo: '', periodo: 'monthly', alvo: '5' })).toMatch(/tipo/);
    expect(validarMeta({ tipo: 'interactions', periodo: 'x', alvo: '5' })).toMatch(/período/);
    expect(validarMeta({ tipo: 'interactions', periodo: 'monthly', alvo: '0' })).toMatch(/maior que zero/);
    expect(validarMeta({ tipo: 'interactions', periodo: 'monthly', alvo: '2,5' })).toMatch(/inteiro/);
    expect(validarMeta({ tipo: 'deals_value', periodo: 'monthly', alvo: '15000,50' })).toBeNull();
    expect(validarMeta({ tipo: 'proposals', periodo: 'weekly', alvo: '12' })).toBeNull();
  });
  it('meta de vendas: inteiro e período coerente', () => {
    const ok = { tipo: 'interactions', alvo: '100', inicio: '2026-12-01', fim: '2026-12-31' };
    expect(validarMetaVendas(ok)).toBeNull();
    expect(validarMetaVendas({ ...ok, alvo: '1.5' })).toMatch(/inteiro/);
    expect(validarMetaVendas({ ...ok, fim: '2026-11-30' })).toMatch(/antes do início/);
    expect(validarMetaVendas({ ...ok, inicio: '' })).toMatch(/início e o fim/);
  });
  it('início do período: semana na segunda, mês, trimestre e ano', () => {
    const quarta = new Date(2026, 11, 9); // 09/12/2026 é quarta
    expect(inicioDoPeriodo('daily', quarta)).toBe('2026-12-09');
    expect(inicioDoPeriodo('weekly', quarta)).toBe('2026-12-07');
    expect(inicioDoPeriodo('monthly', quarta)).toBe('2026-12-01');
    expect(inicioDoPeriodo('quarterly', quarta)).toBe('2026-10-01');
    expect(inicioDoPeriodo('yearly', quarta)).toBe('2026-01-01');
  });
  it('percentual limitado a 0–100', () => {
    expect(percentual(50, 200)).toBe(25);
    expect(percentual(300, 200)).toBe(100);
    expect(percentual(null, 200)).toBe(0);
    expect(percentual(5, 0)).toBe(0);
  });
});

describe('Meu dia — adiar lembrete', () => {
  it('lembrete futuro anda as horas pedidas a partir da própria data', () => {
    const daqui2h = new Date(2026, 11, 9, 12, 0).toISOString();
    expect(horasParaAdiar(daqui2h, agora, 1)).toBe(1);
    expect(horasParaAdiar(daqui2h, agora, 24)).toBe(24);
  });

  it('lembrete vencido vai para daqui a X horas, não para X horas depois da data antiga', () => {
    const ontem = new Date(2026, 11, 8, 10, 0).toISOString();
    expect(horasParaAdiar(ontem, agora, 1)).toBe(25);
    const meiaHoraAtras = new Date(2026, 11, 9, 9, 30).toISOString();
    expect(horasParaAdiar(meiaHoraAtras, agora, 1)).toBe(2);
  });
});
