import { describe, expect, it } from 'vitest';
import {
  ErroDeRegra,
  LIMITE_LOTE,
  avaliarAtribuicaoTerritorio,
  cnpjsDivergem,
  confirmacaoDigitadaOk,
  dataLocalHoje,
  distribuicaoPrevista,
  falhaDoResultado,
  lerResultadoRpc,
  normalizarIds,
  sanitizarBusca,
  somarDias,
  territoriosCompativeis,
  validarDataFollowup,
  validarEmpresaCliente,
  validarHierarquia,
  validarMembroGrupo,
  validarMescla,
  validarNovoGrupo,
  validarObservacao,
  validarRedistribuicao,
  validarSdr,
  validarSelecaoLote,
  validarStatusLote,
  validarVendedorDestino,
  type TerritorioLite,
  type VendedorLite,
} from '@/hooks/carteiraLoteRegras';

const id = (n: number) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const A = id(1);
const B = id(2);
const C = id(3);

describe('seleção em lote', () => {
  it('remove duplicados, vazios e ids inválidos', () => {
    expect(normalizarIds([A, ` ${A} `, '', 'abc', B])).toEqual([A, B]);
  });
  it('exige ao menos uma empresa', () => {
    expect(() => validarSelecaoLote([])).toThrow(ErroDeRegra);
    expect(() => validarSelecaoLote(['x'])).toThrow('Selecione ao menos');
  });
  it('aceita exatamente o limite e recusa acima dele', () => {
    const ids = Array.from({ length: LIMITE_LOTE }, (_, i) => id(i + 1));
    expect(validarSelecaoLote(ids)).toHaveLength(LIMITE_LOTE);
    expect(() => validarSelecaoLote([...ids, id(9999)])).toThrow(`Limite de ${LIMITE_LOTE}`);
  });
  it('duplicados não contam para o limite', () => {
    expect(validarSelecaoLote([A, A, A])).toEqual([A]);
  });
});

describe('status em lote', () => {
  it('aceita os três status do banco', () => {
    expect(validarStatusLote('ativo')).toBe('ativo');
    expect(validarStatusLote('inativo')).toBe('inativo');
    expect(validarStatusLote('suspenso')).toBe('suspenso');
  });
  it('recusa outros valores (o banco estouraria o cast do enum)', () => {
    expect(() => validarStatusLote('Ativo')).toThrow(ErroDeRegra);
    expect(() => validarStatusLote('')).toThrow(ErroDeRegra);
    expect(() => validarStatusLote('excluido')).toThrow(ErroDeRegra);
  });
});

describe('vendedor de destino', () => {
  const base: VendedorLite = { id: 7, name: 'Ana', is_active: true, is_vendedor: true, is_sdr: false, afastado_ate: null };
  it('aceita vendedor ativo e disponível', () => {
    expect(validarVendedorDestino(base, '2026-12-09').id).toBe(7);
  });
  it('recusa ausente, inativo e não vendedor', () => {
    expect(() => validarVendedorDestino(null)).toThrow('Escolha');
    expect(() => validarVendedorDestino({ ...base, is_active: false })).toThrow('inativo');
    expect(() => validarVendedorDestino({ ...base, is_vendedor: false })).toThrow('não está cadastrado');
  });
  it('recusa afastado até hoje ou depois, aceita afastamento vencido', () => {
    expect(() => validarVendedorDestino({ ...base, afastado_ate: '2026-12-09' }, '2026-12-09')).toThrow('09/12/2026');
    expect(() => validarVendedorDestino({ ...base, afastado_ate: '2026-12-20' }, '2026-12-09')).toThrow('afastado');
    expect(validarVendedorDestino({ ...base, afastado_ate: '2026-12-08' }, '2026-12-09').id).toBe(7);
  });
});

describe('follow-up em lote', () => {
  const hoje = '2026-12-09';
  it('formata a data local sem deslocar o dia', () => {
    expect(dataLocalHoje(new Date(2026, 0, 5, 23, 59))).toBe('2026-01-05');
  });
  it('soma dias atravessando mês e ano', () => {
    expect(somarDias('2026-12-30', 3)).toBe('2027-01-02');
    expect(somarDias('2027-01-01', 365)).toBe('2028-01-01');
  });
  it('aceita hoje e o limite de 365 dias', () => {
    expect(validarDataFollowup(hoje, hoje)).toBe(hoje);
    expect(validarDataFollowup(somarDias(hoje, 365), hoje)).toBe('2027-12-09');
  });
  it('recusa passado, além do limite, vazio e data inexistente', () => {
    expect(() => validarDataFollowup('2026-12-08', hoje)).toThrow('passado');
    expect(() => validarDataFollowup(somarDias(hoje, 366), hoje)).toThrow('365');
    expect(() => validarDataFollowup('', hoje)).toThrow('válida');
    expect(() => validarDataFollowup('2026-02-30', hoje)).toThrow('válida');
    expect(() => validarDataFollowup('09/12/2026', hoje)).toThrow('válida');
  });
  it('observação: vazia vira null, limita 500', () => {
    expect(validarObservacao('   ')).toBeNull();
    expect(validarObservacao(' ligar ')).toBe('ligar');
    expect(validarObservacao('a'.repeat(500))).toHaveLength(500);
    expect(() => validarObservacao('a'.repeat(501))).toThrow('500');
  });
});

describe('confirmação digitada', () => {
  it('ignora caixa e espaços nas pontas, exige a frase inteira', () => {
    expect(confirmacaoDigitadaOk(' mesclar ', 'MESCLAR')).toBe(true);
    expect(confirmacaoDigitadaOk('MESCLA', 'MESCLAR')).toBe(false);
    expect(confirmacaoDigitadaOk('', 'MESCLAR')).toBe(false);
  });
});

describe('redistribuição', () => {
  const base = { usuarioLogadoId: A, deUserId: A, destinos: [B, C], totalEmpresas: 10 };
  it('aceita destinos distintos e devolve sem duplicados', () => {
    expect(validarRedistribuicao({ ...base, destinos: [B, B, C] })).toEqual([B, C]);
  });
  it('só permite redistribuir a própria carteira', () => {
    expect(() => validarRedistribuicao({ ...base, deUserId: B })).toThrow('sua própria');
    expect(() => validarRedistribuicao({ ...base, usuarioLogadoId: null })).toThrow(ErroDeRegra);
  });
  it('recusa carteira vazia, sem destino, destino igual à origem e destinos demais', () => {
    expect(() => validarRedistribuicao({ ...base, totalEmpresas: 0 })).toThrow('não tem empresas');
    expect(() => validarRedistribuicao({ ...base, destinos: [] })).toThrow('ao menos um');
    expect(() => validarRedistribuicao({ ...base, destinos: [A, B] })).toThrow('você mesmo');
    const muitos = Array.from({ length: 21 }, (_, i) => id(100 + i));
    expect(() => validarRedistribuicao({ ...base, destinos: muitos })).toThrow('no máximo 20');
  });
  it('prevê o rodízio: os primeiros destinos ficam com o resto', () => {
    expect(distribuicaoPrevista(10, 3)).toEqual([4, 3, 3]);
    expect(distribuicaoPrevista(2, 3)).toEqual([1, 1, 0]);
    expect(distribuicaoPrevista(0, 3)).toEqual([]);
    expect(distribuicaoPrevista(5, 0)).toEqual([]);
  });
});

describe('mescla de duplicadas', () => {
  const a = { id: A, cnpj: '12.345.678/0001-90' };
  const b = { id: B, cnpj: '12345678000190' };
  it('compara CNPJ só pelos dígitos e ignora ausentes', () => {
    expect(cnpjsDivergem(a.cnpj, b.cnpj)).toBe(false);
    expect(cnpjsDivergem(a.cnpj, '98.765.432/0001-10')).toBe(true);
    expect(cnpjsDivergem(null, a.cnpj)).toBe(false);
    expect(cnpjsDivergem('', '')).toBe(false);
  });
  it('devolve manter e mesclar', () => {
    expect(validarMescla({ manter: a, mesclar: b, cnpjDivergenteConfirmado: false })).toEqual({ keepId: A, mergeId: B });
  });
  it('recusa faltando uma ou as duas iguais', () => {
    expect(() => validarMescla({ manter: null, mesclar: b, cnpjDivergenteConfirmado: false })).toThrow('Escolha');
    expect(() => validarMescla({ manter: a, mesclar: { ...a }, cnpjDivergenteConfirmado: false })).toThrow('diferentes');
  });
  it('CNPJ divergente exige confirmação extra', () => {
    const outra = { id: C, cnpj: '98765432000110' };
    expect(() => validarMescla({ manter: a, mesclar: outra, cnpjDivergenteConfirmado: false })).toThrow('CNPJs');
    expect(validarMescla({ manter: a, mesclar: outra, cnpjDivergenteConfirmado: true }).mergeId).toBe(C);
  });
});

describe('grupo econômico', () => {
  it('normaliza nome e descrição', () => {
    expect(validarNovoGrupo({ nome: '  Grupo   Alfa ', descricao: '  ', empresaPrincipalId: A })).toEqual({
      nome: 'Grupo Alfa',
      descricao: null,
      empresaPrincipalId: A,
    });
  });
  it('limites do nome (3 a 120) e da descrição (500)', () => {
    expect(() => validarNovoGrupo({ nome: 'ab', descricao: '', empresaPrincipalId: A })).toThrow('3 caracteres');
    expect(validarNovoGrupo({ nome: 'abc', descricao: '', empresaPrincipalId: A }).nome).toBe('abc');
    expect(validarNovoGrupo({ nome: 'a'.repeat(120), descricao: '', empresaPrincipalId: A }).nome).toHaveLength(120);
    expect(() => validarNovoGrupo({ nome: 'a'.repeat(121), descricao: '', empresaPrincipalId: A })).toThrow('120');
    expect(() => validarNovoGrupo({ nome: 'abc', descricao: 'x'.repeat(501), empresaPrincipalId: A })).toThrow('500');
  });
  it('exige empresa principal', () => {
    expect(() => validarNovoGrupo({ nome: 'abc', descricao: '', empresaPrincipalId: null })).toThrow('principal');
  });
  it('membro: valida papel e protege a empresa principal', () => {
    const ok = { grupoId: A, empresaId: B, papel: 'branch', empresaPrincipalDoGrupoId: C };
    expect(validarMembroGrupo(ok).papel).toBe('branch');
    expect(() => validarMembroGrupo({ ...ok, papel: 'main' })).toThrow('Papel inválido');
    expect(() => validarMembroGrupo({ ...ok, empresaPrincipalDoGrupoId: B })).toThrow('principal do grupo');
    expect(() => validarMembroGrupo({ ...ok, grupoId: null })).toThrow('grupo');
    expect(() => validarMembroGrupo({ ...ok, empresaId: 'x' })).toThrow('empresa');
  });
});

describe('hierarquia de cooperativas', () => {
  it('CENTRAL ignora central e singular', () => {
    expect(validarHierarquia({ empresaId: A, tipo: 'CENTRAL', centralId: B, singularId: C })).toEqual({
      empresaId: A, tipo: 'CENTRAL', centralId: null, singularId: null,
    });
  });
  it('SINGULAR exige central e descarta singular', () => {
    expect(() => validarHierarquia({ empresaId: A, tipo: 'SINGULAR', centralId: null, singularId: null })).toThrow('central');
    expect(validarHierarquia({ empresaId: A, tipo: 'SINGULAR', centralId: B, singularId: C })).toMatchObject({ centralId: B, singularId: null });
  });
  it('PAC exige singular; central é opcional', () => {
    expect(() => validarHierarquia({ empresaId: A, tipo: 'PAC', centralId: B, singularId: null })).toThrow('singular');
    expect(validarHierarquia({ empresaId: A, tipo: 'PAC', centralId: null, singularId: C })).toMatchObject({ centralId: null, singularId: C });
  });
  it('recusa tipo fora da lista, vínculo consigo mesma e central igual à singular', () => {
    expect(() => validarHierarquia({ empresaId: A, tipo: 'CONFEDERACAO', centralId: null, singularId: null })).toThrow('CENTRAL, SINGULAR ou PAC');
    expect(() => validarHierarquia({ empresaId: A, tipo: 'SINGULAR', centralId: A, singularId: null })).toThrow('própria');
    expect(() => validarHierarquia({ empresaId: A, tipo: 'PAC', centralId: B, singularId: B })).toThrow('diferentes');
    expect(() => validarHierarquia({ empresaId: null, tipo: 'CENTRAL', centralId: null, singularId: null })).toThrow('empresa');
  });
});

describe('território', () => {
  const t = (n: number, over: Partial<TerritorioLite> = {}): TerritorioLite => ({
    id: id(n), name: `T${n}`, states: ['SP'], cities: null, manager_id: id(900 + n), is_active: true, ...over,
  });
  it('casa por UF ou cidade, só territórios ativos, comparação exata', () => {
    const lista = [t(1), t(2, { states: ['RJ'], cities: ['Campinas'] }), t(3, { is_active: false })];
    expect(territoriosCompativeis([{ estado: 'SP', cidade: null }], lista).map((x) => x.name)).toEqual(['T1']);
    expect(territoriosCompativeis([{ estado: 'MG', cidade: 'Campinas' }], lista).map((x) => x.name)).toEqual(['T2']);
    expect(territoriosCompativeis([{ estado: 'sp', cidade: null }], lista)).toEqual([]);
  });
  it('libera quando há um único responsável diferente do usuário', () => {
    const r = avaliarAtribuicaoTerritorio([{ estado: 'SP', cidade: null }], [t(1)], id(1));
    expect(r.podeAtribuir).toBe(true);
    expect(r.territorio?.name).toBe('T1');
  });
  it('bloqueia sem endereço, sem território, sem responsável, ambíguo e sem efeito', () => {
    expect(avaliarAtribuicaoTerritorio([], [t(1)], id(1)).podeAtribuir).toBe(false);
    expect(avaliarAtribuicaoTerritorio([{ estado: null, cidade: null }], [t(1)], id(1)).motivo).toContain('endereço');
    expect(avaliarAtribuicaoTerritorio([{ estado: 'AM', cidade: null }], [t(1)], id(1)).motivo).toContain('Nenhum território');
    expect(avaliarAtribuicaoTerritorio([{ estado: 'SP', cidade: null }], [t(1, { manager_id: null })], id(1)).motivo).toContain('sem dono');
    expect(avaliarAtribuicaoTerritorio([{ estado: 'SP', cidade: null }], [t(1), t(2)], id(1)).motivo).toContain('sem critério');
    expect(avaliarAtribuicaoTerritorio([{ estado: 'SP', cidade: null }], [t(1)], id(901)).motivo).toContain('já está');
  });
  it('dois territórios com o mesmo responsável não são ambíguos', () => {
    const mesmo = id(950);
    const r = avaliarAtribuicaoTerritorio([{ estado: 'SP', cidade: null }], [t(1, { manager_id: mesmo }), t(2, { manager_id: mesmo })], id(1));
    expect(r.podeAtribuir).toBe(true);
  });
});

describe('cliente e SDR', () => {
  it('SDR exige cliente, id positivo inteiro e nome', () => {
    expect(validarSdr({ customerId: A, sdrId: 5, sdrNome: ' Bia ' })).toEqual({ customerId: A, sdrId: 5, sdrNome: 'Bia' });
    expect(() => validarSdr({ customerId: null, sdrId: 5, sdrNome: 'Bia' })).toThrow('Cliente');
    expect(() => validarSdr({ customerId: A, sdrId: null, sdrNome: 'Bia' })).toThrow('SDR');
    expect(() => validarSdr({ customerId: A, sdrId: 0, sdrNome: 'Bia' })).toThrow('SDR');
    expect(() => validarSdr({ customerId: A, sdrId: 1.5, sdrNome: 'Bia' })).toThrow('SDR');
    expect(() => validarSdr({ customerId: A, sdrId: 5, sdrNome: '  ' })).toThrow('nome');
  });
  it('criar cliente: vendedor é opcional mas, se vier, positivo', () => {
    expect(validarEmpresaCliente(A, null)).toEqual({ empresaId: A, vendedorId: null });
    expect(validarEmpresaCliente(A, 3).vendedorId).toBe(3);
    expect(() => validarEmpresaCliente(null, 3)).toThrow('empresa');
    expect(() => validarEmpresaCliente(A, -1)).toThrow('Vendedor');
  });
});

describe('resultado das RPCs e busca', () => {
  it('detecta falha sinalizada no corpo', () => {
    expect(falhaDoResultado(lerResultadoRpc({ success: true }))).toBeNull();
    expect(falhaDoResultado(lerResultadoRpc({ success: false, message: 'Cliente já existe para esta empresa' }))).toBe('Cliente já existe para esta empresa');
    expect(falhaDoResultado(lerResultadoRpc({ status: 'error', message: 'Empresa não encontrada' }))).toBe('Empresa não encontrada');
    expect(falhaDoResultado(lerResultadoRpc({ error: 'No valid fields to update' }))).toBe('No valid fields to update');
    expect(falhaDoResultado(lerResultadoRpc({ scheduled: 3 }))).toBeNull();
  });
  it('recusa resposta que não é objeto', () => {
    expect(() => lerResultadoRpc(null)).toThrow(ErroDeRegra);
    expect(() => lerResultadoRpc('ok')).toThrow(ErroDeRegra);
  });
  it('sanitiza a busca para não quebrar o filtro do PostgREST', () => {
    expect(sanitizarBusca(' ac%me,(x)_ ')).toBe('ac me x');
  });
});
