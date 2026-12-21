import { describe, expect, it } from 'vitest';
import {
  avaliarAvisosRotacao, classificarStatus, interpretarRotacao, normalizarBusca, resumirDiagnostico, validarBusca, validarRotacao,
  type EstadoRotacao,
} from '../useRodizioAcoes';

const ID = '0b9f1d2e-3a4b-4c5d-8e6f-7a8b9c0d1e2f';
const estado = (o: Partial<EstadoRotacao> = {}): EstadoRotacao => ({
  segmento: 'INATIVO', pool_frio: false, ciclo_sdr: 1, ciclo_closer: 1, proxima_rotacao_sdr: '2026-01-01', proxima_rotacao_closer: '2026-01-01',
  bloqueado_ate: null, sdrs_visitados: [], closers_visitados: [], ...o,
});

describe('rodízio avulso', () => {
  it('valida cliente e motivo', () => {
    expect(validarRotacao('', 'sdr', '')).toMatch(/Escolha/);
    expect(validarRotacao('abc', 'closer', 'RODIZIO')).toMatch(/Escolha/);
    expect(validarRotacao(ID, 'sdr', '')).toBeNull();
    expect(validarRotacao(ID, 'closer', 'ab')).toMatch(/motivo/);
    expect(validarRotacao(ID, 'closer', 'abc')).toBeNull();
    expect(validarRotacao(ID, 'closer', 'x'.repeat(80))).toBeNull();
    expect(validarRotacao(ID, 'closer', 'x'.repeat(81))).toMatch(/80/);
    expect(validarRotacao(ID, 'closer', '   ')).toMatch(/motivo/);
  });
  it('busca: limpa caracteres de filtro e exige 3 letras', () => {
    expect(normalizarBusca(' a,b(c)%*_  d ')).toBe('a b c d');
    expect(validarBusca('ab')).toMatch(/3 letras/);
    expect(validarBusca('a,,')).toMatch(/3 letras/);
    expect(validarBusca('abc')).toBeNull();
  });
  it('avisos espelham o motor', () => {
    expect(avaliarAvisosRotacao(estado(), 'closer', '2026-06-01')).toEqual([]);
    expect(avaliarAvisosRotacao(null, 'sdr', '2026-06-01')).toHaveLength(1);
    expect(avaliarAvisosRotacao(estado({ pool_frio: true }), 'sdr', '2026-06-01')[0]).toMatch(/pool frio/);
    expect(avaliarAvisosRotacao(estado({ segmento: 'ATIVO' }), 'sdr', '2026-06-01')[0]).toMatch(/ATIVO/);
    expect(avaliarAvisosRotacao(estado({ bloqueado_ate: '2026-06-01' }), 'sdr', '2026-06-01')[0]).toMatch(/bloqueio/);
    expect(avaliarAvisosRotacao(estado({ bloqueado_ate: '2026-05-31' }), 'sdr', '2026-06-01')).toEqual([]);
    expect(avaliarAvisosRotacao(estado({ proxima_rotacao_closer: '2026-06-02' }), 'closer', '2026-06-01')[0]).toMatch(/antecipada/);
    expect(avaliarAvisosRotacao(estado({ proxima_rotacao_closer: '2026-06-02' }), 'sdr', '2026-06-01')).toEqual([]);
  });
  it('interpreta a resposta da RPC (status vem no JSON)', () => {
    expect(interpretarRotacao({ status: 'success', novo_id: 7, novo_nome: 'Ana' }, 'closer')).toMatchObject({ tipo: 'sucesso', mensagem: expect.stringContaining('Ana') });
    expect(interpretarRotacao({ status: 'success', novo_id: 7 }, 'sdr').mensagem).toMatch(/vendedor 7/);
    expect(interpretarRotacao({ status: 'skip', message: 'Nenhum SDR elegível' }, 'sdr')).toMatchObject({ tipo: 'aviso', mensagem: 'Nenhum SDR elegível' });
    expect(interpretarRotacao({ status: 'error', message: 'Cliente não encontrado' }, 'sdr').tipo).toBe('erro');
    expect(() => interpretarRotacao({ status: 'outro' }, 'sdr')).toThrow();
    expect(() => interpretarRotacao(null, 'sdr')).toThrow();
  });
});

describe('diagnóstico de funções', () => {
  it('classifica o veredito em texto do banco', () => {
    expect(classificarStatus('✓ OK')).toBe('ok');
    expect(classificarStatus('⚠ NORMALIZAR')).toBe('atencao');
    expect(classificarStatus('✗ FALTA')).toBe('falha');
  });
  it('resume por situação', () => {
    const i = (status: string) => ({ categoria: 'c', item: 'i', status, detalhes: '' });
    expect(resumirDiagnostico([])).toEqual({ total: 0, ok: 0, atencao: 0, falha: 0 });
    expect(resumirDiagnostico([i('✓ OK'), i('✓ OK'), i('⚠ NORMALIZAR'), i('✗ FALTA')])).toEqual({ total: 4, ok: 2, atencao: 1, falha: 1 });
  });
});
