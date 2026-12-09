import { describe, expect, it } from 'vitest';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  BUSCA_LIMITE_MAXIMO,
  FILTROS_VAZIOS,
  lerEstatisticas,
  lerRecalculoEmLote,
  lerResultadoBusca,
  mensagemRecalculoEmLote,
  montarArgsBusca,
  totalDePaginas,
  traduzirErroDeRecalculo,
  validarFiltrosBusca,
  validarIdParceiro,
} from '@/hooks/parceirosRotinasRegras';

const ID = '3f2b8c1e-9d4a-4e6b-8a1c-0b7c504dfeef';

describe('validarFiltrosBusca / montarArgsBusca', () => {
  it('filtros vazios não enviam filtro algum e usam a primeira página', () => {
    expect(montarArgsBusca(FILTROS_VAZIOS)).toEqual({ p_limit: 25, p_offset: 0 });
  });

  it('envia só os filtros preenchidos e calcula o offset pela página', () => {
    const args = montarArgsBusca({ termo: '  Rápido ', homologado: 'nao', segmento: 'bom', estado: 'SP', pagina: 3 });
    expect(args).toEqual({ p_termo: 'Rápido', p_homologado: false, p_segment_code: 'bom', p_estado: 'SP', p_limit: 25, p_offset: 75 });
  });

  it('homologado "sim" vira true', () => {
    expect(montarArgsBusca({ ...FILTROS_VAZIOS, homologado: 'sim' }).p_homologado).toBe(true);
  });

  it('aceita o limite de caracteres e recusa o excesso', () => {
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, termo: 'a'.repeat(100) })).toBeNull();
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, termo: 'a'.repeat(101) })).toMatch(/no máximo 100/);
  });

  it('recusa UF, segmento e página inválidos', () => {
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, estado: 'XX' })).toMatch(/estado/i);
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, segmento: 'Bom; drop' })).toMatch(/Segmento/);
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, pagina: -1 })).toMatch(/Página/);
    expect(validarFiltrosBusca({ ...FILTROS_VAZIOS, pagina: 1.5 })).toMatch(/Página/);
  });

  it('lança ErroDeRegra para filtro inválido ou tamanho de página fora do limite', () => {
    expect(() => montarArgsBusca({ ...FILTROS_VAZIOS, estado: 'ZZ' })).toThrow(ErroDeRegra);
    expect(() => montarArgsBusca(FILTROS_VAZIOS, 0)).toThrow(ErroDeRegra);
    expect(() => montarArgsBusca(FILTROS_VAZIOS, BUSCA_LIMITE_MAXIMO + 1)).toThrow(ErroDeRegra);
    expect(montarArgsBusca(FILTROS_VAZIOS, BUSCA_LIMITE_MAXIMO).p_limit).toBe(100);
  });
});

describe('validarIdParceiro', () => {
  it('aceita UUID e recusa o resto', () => {
    expect(validarIdParceiro(ID)).toBeNull();
    expect(validarIdParceiro(` ${ID.toUpperCase()} `)).toBeNull();
    expect(validarIdParceiro('')).not.toBeNull();
    expect(validarIdParceiro('123')).not.toBeNull();
  });
});

describe('lerResultadoBusca', () => {
  it('lê fornecedores', () => {
    const r = lerResultadoBusca('fornecedor', {
      total: 2,
      results: [
        { fornecedor: 'Alfa', cnpj: '1', homologado: true, score_geral: '82.5', classificacao: 'Bom', segment_code: 'bom', trend: 'estavel', total_avaliacoes: 3, estado: 'SP', supplier_id: ID },
        { fornecedor: 'Sem id', supplier_id: null },
      ],
    });
    expect(r.total).toBe(2);
    expect(r.itens).toHaveLength(1);
    expect(r.itens[0]).toMatchObject({ id: ID, nome: 'Alfa', homologado: true, scoreGeral: 82.5, estado: 'SP' });
  });

  it('lê transportadoras e tolera lista vazia ou ausente', () => {
    const r = lerResultadoBusca('transportadora', { total: 1, results: [{ transportadora: 'Beta', carrier_id: ID, homologado: null }] });
    expect(r.itens[0]).toMatchObject({ nome: 'Beta', homologado: null, scoreGeral: null });
    expect(lerResultadoBusca('transportadora', { total: 0, results: [] })).toEqual({ total: 0, itens: [] });
    expect(lerResultadoBusca('fornecedor', { total: 0 }).itens).toEqual([]);
  });

  it('resposta que não é objeto vira ErroDeRegra', () => {
    expect(() => lerResultadoBusca('fornecedor', null)).toThrow(ErroDeRegra);
    expect(() => lerResultadoBusca('fornecedor', [])).toThrow(ErroDeRegra);
  });
});

describe('totalDePaginas', () => {
  it('arredonda para cima e nunca devolve menos de 1', () => {
    expect(totalDePaginas(0)).toBe(1);
    expect(totalDePaginas(25)).toBe(1);
    expect(totalDePaginas(26)).toBe(2);
    expect(totalDePaginas(-5)).toBe(1);
  });
});

describe('lerEstatisticas', () => {
  const base = {
    transportadora: 'Beta', cnpj: '2', homologado: true, data_homologacao: '2026-01-10',
    homologacao: { status: 'homologado', validade: '2027-01-10', dias_restantes: 30, avaliador: 'Ana' },
    score: { geral: 80, pontualidade: 90, conservacao: 70, preco_frete: 60, rastreamento: 50, cobertura: 40, classificacao: 'Bom', trend: 'melhorando', total_avaliacoes: 4, ultima_avaliacao: '2026-02-01' },
    ultimas_avaliacoes: [{ data: '2026-02-01', referencia: 'NF 10', nota_geral: 4.5, avaliador: 'Ana', comentario: null }],
    historico_score: [{ data: '2026-02-01T10:00:00Z', score: 80, mudanca: 2, segmento: 'bom', trend: 'estavel' }],
  };

  it('lê a ficha da transportadora com os cinco critérios', () => {
    const f = lerEstatisticas('transportadora', base);
    expect(f.nome).toBe('Beta');
    expect(f.score?.criterios.map((c) => c.chave)).toEqual(['pontualidade', 'conservacao', 'preco_frete', 'rastreamento', 'cobertura']);
    expect(f.score?.criterios[0].valor).toBe(90);
    expect(f.avaliacoes[0].nota).toBe(4.5);
    expect(f.historico[0].mudanca).toBe(2);
  });

  it('lê a ficha do fornecedor com os quatro critérios e tolera blocos nulos', () => {
    const f = lerEstatisticas('fornecedor', { fornecedor: 'Alfa', homologado: false, homologacao: null, score: null, ultimas_avaliacoes: [], historico_score: [] });
    expect(f.nome).toBe('Alfa');
    expect(f.score).toBeNull();
    expect(f.homologacao).toBeNull();
    expect(f.avaliacoes).toEqual([]);
  });

  it('parceiro inexistente (success:false) vira ErroDeRegra com a mensagem do banco', () => {
    expect(() => lerEstatisticas('fornecedor', { success: false, error: 'Fornecedor não encontrado' })).toThrow('Fornecedor não encontrado');
    expect(() => lerEstatisticas('fornecedor', 'x')).toThrow(ErroDeRegra);
  });
});

describe('recálculo em lote', () => {
  it('lê o total recalculado', () => {
    expect(lerRecalculoEmLote({ recalculated: 7, executed_at: '2026-03-01T00:00:00Z' })).toEqual({ recalculados: 7, executadoEm: '2026-03-01T00:00:00Z' });
    expect(lerRecalculoEmLote({ recalculated: 0 }).recalculados).toBe(0);
  });

  it('resposta sem contagem é erro', () => {
    expect(() => lerRecalculoEmLote({})).toThrow(ErroDeRegra);
    expect(() => lerRecalculoEmLote(null)).toThrow(ErroDeRegra);
  });

  it('mensagens no singular, plural e vazio', () => {
    expect(mensagemRecalculoEmLote('fornecedor', 0)).toMatch(/Nenhum fornecedor/);
    expect(mensagemRecalculoEmLote('fornecedor', 1)).toBe('Score recalculado para 1 fornecedor.');
    expect(mensagemRecalculoEmLote('transportadora', 2)).toBe('Score recalculado para 2 transportadoras.');
  });

  it('erro de RLS vira orientação sobre MFA; outros erros passam', () => {
    expect(traduzirErroDeRecalculo('new row violates row-level security policy for table "carrier_scores"')).toMatch(/MFA/);
    expect(traduzirErroDeRecalculo('falha qualquer')).toBe('falha qualquer');
    expect(traduzirErroDeRecalculo('')).toMatch(/Não foi possível/);
  });
});
