import { describe, expect, it } from 'vitest';
import {
  ENTRADA_VAZIA,
  descricaoDoFiltro,
  entradaDoRelatorio,
  montarQueryConfig,
  problemasDoRelatorio,
} from '@/types/relatoriosSalvos';
import {
  diferencasDaComparacao,
  diferencasEntreVersoes,
  rotuloDaAcao,
  semCamposTecnicos,
  valorResumido,
} from '@/types/historicoEntidade';
import {
  modeloQueASugestaoEscolhe,
  problemasDoModelo,
  type EntradaDeModelo,
  type ModeloDeGatilho,
} from '@/types/gatilhos';

describe('query_config dos relatórios', () => {
  it('não manda chave vazia: o corpo da função testa IS NULL, e "" filtraria por vazio', () => {
    expect(montarQueryConfig(ENTRADA_VAZIA)).toEqual({});
    expect(montarQueryConfig({ ...ENTRADA_VAZIA, status: 'todos', segment: '   ' })).toEqual({});
  });

  it('manda só as duas chaves que o corpo lê', () => {
    expect(
      montarQueryConfig({ ...ENTRADA_VAZIA, status: 'ativo', segment: ' gráfica ' }),
    ).toEqual({ status: 'ativo', segment: 'gráfica' });
  });

  it('descreve o filtro salvo em português', () => {
    expect(descricaoDoFiltro({})).toBe('Sem filtro: todas as empresas');
    expect(descricaoDoFiltro({ status: 'ativo', segment: 'gráfica' })).toBe(
      'status ativo · ramo contém “gráfica”',
    );
    expect(descricaoDoFiltro(null)).toBe('Sem filtro: todas as empresas');
  });

  it('exige nome de verdade, que o NOT NULL do banco não garante', () => {
    expect(problemasDoRelatorio({ ...ENTRADA_VAZIA, name: '  ' })).toHaveLength(1);
    expect(problemasDoRelatorio({ ...ENTRADA_VAZIA, name: 'Empresas ativas' })).toHaveLength(0);
  });

  it('reabre um relatório salvo no formulário e volta ao mesmo query_config', () => {
    const salvo = {
      id: 'r1',
      name: 'Gráficas ativas',
      description: null,
      report_type: 'table',
      is_public: true,
      owner_name: 'Ana',
      run_count: 0,
      last_run_at: null,
    };
    const entrada = entradaDoRelatorio(salvo, { status: 'ativo', segment: 'gráfica' });
    expect(entrada).toEqual({
      name: 'Gráficas ativas',
      description: '',
      report_type: 'table',
      status: 'ativo',
      segment: 'gráfica',
      is_public: true,
    });
    expect(montarQueryConfig(entrada)).toEqual({ status: 'ativo', segment: 'gráfica' });
  });

  it('valor fora do conhecido no relatório salvo cai no padrão do formulário', () => {
    const salvo = {
      id: 'r2', name: 'X', description: 'd', report_type: 'outro', is_public: null,
      owner_name: null, run_count: null, last_run_at: null,
    };
    const entrada = entradaDoRelatorio(salvo, { status: 'arquivado' });
    expect(entrada.status).toBe('todos');
    expect(entrada.report_type).toBe('summary');
    expect(entrada.is_public).toBe(false);
    expect(montarQueryConfig(entrada)).toEqual({});
  });
});

describe('diferenças entre versões', () => {
  it('considera chave que existe só num lado', () => {
    const d = diferencasEntreVersoes({ a: 1 }, { a: 1, b: 2 });
    expect(d).toEqual([{ campo: 'b', de: undefined, para: 2 }]);
  });

  it('compara em profundidade, sem acusar diferença onde não há', () => {
    expect(diferencasEntreVersoes({ x: { y: [1, 2] } }, { x: { y: [1, 2] } })).toHaveLength(0);
    expect(diferencasEntreVersoes({ x: { y: [1, 2] } }, { x: { y: [2, 1] } })).toHaveLength(1);
  });

  it('usa o `differences` da função quando ela já traz', () => {
    const d = diferencasDaComparacao({
      differences: { nome: { de: 'A', para: 'B' } },
      version1: { id: '1', action: 'UPDATE', data: { nome: 'A', outro: 1 }, date: null },
      version2: { id: '2', action: 'UPDATE', data: { nome: 'B', outro: 2 }, date: null },
    });
    expect(d).toEqual([{ campo: 'nome', de: 'A', para: 'B' }]);
  });

  it('calcula no cliente quando a função ainda não traz', () => {
    const d = diferencasDaComparacao({
      version1: { id: '1', action: 'UPDATE', data: { nome: 'A' }, date: null },
      version2: { id: '2', action: 'UPDATE', data: { nome: 'B' }, date: null },
    });
    expect(d).toEqual([{ campo: 'nome', de: 'A', para: 'B' }]);
  });

  it('esconde os campos técnicos da comparação', () => {
    const d = diferencasEntreVersoes(
      { nome: 'A', search_vector: 'x', version: 1 },
      { nome: 'B', search_vector: 'y', version: 2 },
    );
    expect(d).toHaveLength(3);
    expect(semCamposTecnicos(d).map((x) => x.campo)).toEqual(['nome']);
  });

  it('resume valores sem quebrar a tela e distingue vazio de ausente', () => {
    expect(valorResumido(null)).toBe('—');
    expect(valorResumido('')).toBe('(vazio)');
    expect(valorResumido({ a: 1 })).toBe('{"a":1}');
    expect(valorResumido('x'.repeat(200)).length).toBe(120);
  });

  it('traduz a ação e não esconde uma ação desconhecida', () => {
    expect(rotuloDaAcao('UPDATE')).toBe('Alteração');
    expect(rotuloDaAcao('MERGE')).toBe('MERGE');
    expect(rotuloDaAcao(null)).toBe('Alteração');
  });
});

const MODELO_BASE: EntradaDeModelo = {
  trigger_type_id: 'tt-1',
  template_type: 'message',
  title: 'Convite com prazo',
  content: 'Texto suficientemente longo para passar.',
  trigger_application: '',
  best_for: ['D'],
  combine_with: [],
  success_rate: 70,
  is_active: true,
};

describe('modelos de gatilho', () => {
  it('exige gatilho, título, texto e taxa na faixa', () => {
    expect(problemasDoModelo(MODELO_BASE)).toHaveLength(0);
    expect(problemasDoModelo({ ...MODELO_BASE, trigger_type_id: '' })).toContain(
      'Escolha o gatilho a que este modelo pertence.',
    );
    expect(problemasDoModelo({ ...MODELO_BASE, title: 'ab' })).toHaveLength(1);
    expect(problemasDoModelo({ ...MODELO_BASE, content: 'curto' })).toHaveLength(1);
    expect(problemasDoModelo({ ...MODELO_BASE, success_rate: 101 })).toHaveLength(1);
  });

  it('escolhe o mesmo modelo que a função escolheria: ativo, do gatilho, maior taxa', () => {
    const modelos: ModeloDeGatilho[] = [
      { id: 'm1', trigger_type_id: 'tt-1', template_type: 'message', title: 'A', content: 'x', trigger_application: null, best_for: null, combine_with: null, is_active: true, success_rate: 40, usage_count: 0, created_by: null, created_at: null },
      { id: 'm2', trigger_type_id: 'tt-1', template_type: 'message', title: 'B', content: 'x', trigger_application: null, best_for: null, combine_with: null, is_active: true, success_rate: 90, usage_count: 0, created_by: null, created_at: null },
      { id: 'm3', trigger_type_id: 'tt-1', template_type: 'message', title: 'C', content: 'x', trigger_application: null, best_for: null, combine_with: null, is_active: false, success_rate: 99, usage_count: 0, created_by: null, created_at: null },
      { id: 'm4', trigger_type_id: 'tt-2', template_type: 'message', title: 'D', content: 'x', trigger_application: null, best_for: null, combine_with: null, is_active: true, success_rate: 100, usage_count: 0, created_by: null, created_at: null },
    ];
    expect(modeloQueASugestaoEscolhe(modelos, 'tt-1')?.id).toBe('m2');
    expect(modeloQueASugestaoEscolhe(modelos, 'tt-3')).toBeNull();
  });
});
