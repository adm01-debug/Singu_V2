import { describe, expect, it } from 'vitest';
import {
  APELIDO_MAX,
  LOTE_MAX,
  lerApelidosBitrix,
  mesParaPrimeiroDia,
  montarLoteApelidos,
  validarApelido,
  validarAtualizacaoRealizado,
  validarBriefing,
  validarDesativacaoRede,
  validarGoogleMaps,
  validarImportacaoBitrix,
  validarRemocaoTag,
  validarResolucaoSla,
  validarUsuarioMetas,
  validarVisita,
} from '../qualidadeCadastro.regras';

const ID = '123e4567-e89b-42d3-a456-426614174000';
const ID2 = '123e4567-e89b-42d3-a456-426614174001';
const AGORA = new Date('2026-12-09T12:00:00');

describe('validarApelido', () => {
  it('apara espaços', () => expect(validarApelido('  Zé  ')).toBe('Zé'));
  it('aceita exatamente 100 caracteres', () => {
    expect(validarApelido('a'.repeat(APELIDO_MAX))).toHaveLength(APELIDO_MAX);
  });
  it('recusa vazio, só espaços e nulo', () => {
    expect(() => validarApelido('')).toThrow(/vazio/);
    expect(() => validarApelido('   ')).toThrow(/vazio/);
    expect(() => validarApelido(null)).toThrow(/vazio/);
  });
  it('recusa acima de 100 caracteres', () => {
    expect(() => validarApelido('a'.repeat(APELIDO_MAX + 1))).toThrow(/100/);
  });
});

describe('montarLoteApelidos', () => {
  it('ignora linhas vazias e apara os apelidos', () => {
    const lote = montarLoteApelidos([
      { id: ID, apelido: ' Zé ' },
      { id: ID2, apelido: '  ' },
    ]);
    expect(lote).toEqual([{ id: ID, apelido: 'Zé' }]);
  });
  it('mantém o último valor de ids repetidos', () => {
    const lote = montarLoteApelidos([
      { id: ID, apelido: 'A' },
      { id: ID, apelido: 'B' },
    ]);
    expect(lote).toEqual([{ id: ID, apelido: 'B' }]);
  });
  it('recusa lote sem nenhum apelido', () => {
    expect(() => montarLoteApelidos([{ id: ID, apelido: '' }])).toThrow(/ao menos um/);
    expect(() => montarLoteApelidos([])).toThrow(/ao menos um/);
  });
  it('recusa id que não é UUID (o banco derrubaria o lote todo)', () => {
    expect(() => montarLoteApelidos([{ id: '123', apelido: 'A' }])).toThrow(/inválido/);
  });
  it('recusa apelido acima do limite', () => {
    expect(() => montarLoteApelidos([{ id: ID, apelido: 'x'.repeat(101) }])).toThrow(/100/);
  });
  it('recusa lote acima do teto', () => {
    const grande = Array.from({ length: LOTE_MAX + 1 }, (_, i) => ({
      id: `123e4567-e89b-42d3-a456-${String(i).padStart(12, '0')}`,
      apelido: 'A',
    }));
    expect(() => montarLoteApelidos(grande)).toThrow(/no máximo/);
    expect(montarLoteApelidos(grande.slice(0, LOTE_MAX))).toHaveLength(LOTE_MAX);
  });
});

describe('lerApelidosBitrix / validarImportacaoBitrix', () => {
  it('lê ; , e tab, ignora linhas em branco e cabeçalho', () => {
    const r = lerApelidosBitrix('id;apelido\n10;Zé\n\n20,Maria\n30\tJoão\r\n');
    expect(r.erros).toEqual([]);
    expect(r.itens).toEqual([
      { bitrix_id: 10, apelido: 'Zé' },
      { bitrix_id: 20, apelido: 'Maria' },
      { bitrix_id: 30, apelido: 'João' },
    ]);
  });
  it('mantém o separador dentro do apelido', () => {
    expect(lerApelidosBitrix('5;Silva, Jr').itens[0].apelido).toBe('Silva, Jr');
  });
  it('deduplica por id mantendo o último', () => {
    expect(lerApelidosBitrix('1;A\n1;B').itens).toEqual([{ bitrix_id: 1, apelido: 'B' }]);
  });
  it('aceita o limite do integer e recusa acima', () => {
    expect(lerApelidosBitrix('2147483647;A').erros).toEqual([]);
    expect(lerApelidosBitrix('2147483648;A').erros[0]).toMatch(/intervalo/);
    expect(lerApelidosBitrix('0;A').erros[0]).toMatch(/intervalo/);
  });
  it('aponta linhas inválidas com o número da linha', () => {
    const r = lerApelidosBitrix('abc;A\n12\n13;\n14;' + 'x'.repeat(101));
    expect(r.itens).toEqual([]);
    expect(r.erros).toHaveLength(4);
    expect(r.erros[0]).toMatch(/^Linha 1/);
    expect(r.erros[1]).toMatch(/^Linha 2.*formato/);
    expect(r.erros[2]).toMatch(/^Linha 3.*vazio/);
    expect(r.erros[3]).toMatch(/^Linha 4.*100/);
  });
  it('recusa id decimal ou negativo', () => {
    expect(lerApelidosBitrix('1.5;A').erros).toHaveLength(1);
    expect(lerApelidosBitrix('-3;A').erros).toHaveLength(1);
  });
  it('validarImportacaoBitrix lança no primeiro erro e em texto vazio', () => {
    expect(() => validarImportacaoBitrix('abc;A')).toThrow(/Linha 1/);
    expect(() => validarImportacaoBitrix('  \n ')).toThrow(/ao menos uma linha/);
    expect(validarImportacaoBitrix('7;Zé')).toEqual([{ bitrix_id: 7, apelido: 'Zé' }]);
  });
});

describe('validarDesativacaoRede', () => {
  it('aceita empresa/contato e plataformas do enum', () => {
    expect(validarDesativacaoRede({ tipo: 'company', entidadeId: ID, plataforma: 'google_business' })).toEqual({
      tipo: 'company',
      entidadeId: ID,
      plataforma: 'google_business',
    });
    expect(validarDesativacaoRede({ tipo: 'contact', entidadeId: ID, plataforma: 'x' }).tipo).toBe('contact');
  });
  it('recusa tipo, id e plataforma inválidos', () => {
    expect(() => validarDesativacaoRede({ tipo: 'deal', entidadeId: ID, plataforma: 'x' })).toThrow(/Tipo/);
    expect(() => validarDesativacaoRede({ tipo: 'company', entidadeId: 'abc', plataforma: 'x' })).toThrow(/inválido/);
    expect(() => validarDesativacaoRede({ tipo: 'company', entidadeId: ID, plataforma: 'orkut' })).toThrow(/Plataforma/);
  });
});

describe('validarGoogleMaps', () => {
  const base = { empresaId: ID, url: 'https://maps.app.goo.gl/abc' };
  it('aceita só a URL e normaliza campos opcionais', () => {
    expect(validarGoogleMaps({ ...base, placeId: ' ', handle: '' })).toEqual({
      empresaId: ID,
      url: base.url,
      placeId: undefined,
      handle: undefined,
      latitude: undefined,
      longitude: undefined,
    });
  });
  it('aceita domínios google e vírgula decimal', () => {
    const r = validarGoogleMaps({
      empresaId: ID,
      url: 'https://www.google.com.br/maps/place/X',
      latitude: '-23,5505',
      longitude: '-46.6333',
    });
    expect(r.latitude).toBeCloseTo(-23.5505);
    expect(r.longitude).toBeCloseTo(-46.6333);
  });
  it('aceita coordenadas nos limites', () => {
    const r = validarGoogleMaps({ ...base, latitude: '90', longitude: '-180' });
    expect([r.latitude, r.longitude]).toEqual([90, -180]);
  });
  it('recusa url vazia, malformada, sem http(s) e fora do Google', () => {
    expect(() => validarGoogleMaps({ ...base, url: ' ' })).toThrow(/Informe/);
    expect(() => validarGoogleMaps({ ...base, url: 'maps.google.com' })).toThrow(/URL válida/);
    expect(() => validarGoogleMaps({ ...base, url: 'file://google.com/x' })).toThrow(/URL válida/);
    expect(() => validarGoogleMaps({ ...base, url: 'https://exemplo.com/maps' })).toThrow(/Google Maps/);
    expect(() => validarGoogleMaps({ ...base, url: 'https://notgoogle.com/maps' })).toThrow(/Google Maps/);
  });
  it('recusa coordenadas fora da faixa, não numéricas ou incompletas', () => {
    expect(() => validarGoogleMaps({ ...base, latitude: '91', longitude: '0' })).toThrow(/Latitude/);
    expect(() => validarGoogleMaps({ ...base, latitude: '0', longitude: '180.1' })).toThrow(/Longitude/);
    expect(() => validarGoogleMaps({ ...base, latitude: 'abc', longitude: '0' })).toThrow(/Latitude/);
    expect(() => validarGoogleMaps({ ...base, latitude: '10' })).toThrow(/juntas/);
  });
  it('recusa empresa inválida', () => {
    expect(() => validarGoogleMaps({ ...base, empresaId: '' })).toThrow(/Empresa/);
  });
});

describe('validarVisita', () => {
  const base = {
    empresaId: ID,
    usuarioId: ID2,
    dataHoraLocal: '2026-12-10T14:30',
    tipo: 'commercial',
    duracaoMinutos: '60',
    agora: AGORA,
  };
  it('converte data local para ISO e normaliza observações', () => {
    const v = validarVisita({ ...base, observacoes: '  levar amostra ' });
    expect(v.dataHoraIso).toBe(new Date('2026-12-10T14:30').toISOString());
    expect(v.observacoes).toBe('levar amostra');
    expect(v.duracaoMinutos).toBe(60);
  });
  it('aceita duração nos limites 5 e 480', () => {
    expect(validarVisita({ ...base, duracaoMinutos: '5' }).duracaoMinutos).toBe(5);
    expect(validarVisita({ ...base, duracaoMinutos: '480' }).duracaoMinutos).toBe(480);
  });
  it('recusa duração fora dos limites ou não inteira', () => {
    for (const d of ['4', '481', '0', '-10', '1.5', 'abc', '']) {
      expect(() => validarVisita({ ...base, duracaoMinutos: d })).toThrow(/duração/);
    }
  });
  it('recusa data no passado, vazia e inválida', () => {
    expect(() => validarVisita({ ...base, dataHoraLocal: '2026-12-09T11:59' })).toThrow(/futuro/);
    expect(() => validarVisita({ ...base, dataHoraLocal: '' })).toThrow(/Informe/);
    expect(() => validarVisita({ ...base, dataHoraLocal: 'ontem' })).toThrow(/inválidas/);
  });
  it('recusa tipo inválido, empresa inválida e usuário ausente', () => {
    expect(() => validarVisita({ ...base, tipo: 'festa' })).toThrow(/Tipo/);
    expect(() => validarVisita({ ...base, empresaId: 'x' })).toThrow(/Empresa/);
    expect(() => validarVisita({ ...base, usuarioId: null })).toThrow(/Sessão/);
  });
});

describe('validarRemocaoTag', () => {
  it('mantém a tag exatamente como veio (o banco compara literal)', () => {
    expect(validarRemocaoTag({ empresaId: ID, tag: ' VIP ' }).tag).toBe(' VIP ');
  });
  it('recusa tag vazia e empresa inválida', () => {
    expect(() => validarRemocaoTag({ empresaId: ID, tag: '  ' })).toThrow(/tag/);
    expect(() => validarRemocaoTag({ empresaId: 'x', tag: 'a' })).toThrow(/Empresa/);
  });
});

describe('validarBriefing', () => {
  it('aceita tipos conhecidos', () => {
    expect(validarBriefing({ contatoId: ID, usuarioId: ID2, tipo: 'meeting' }).tipo).toBe('meeting');
  });
  it('recusa tipo, contato e sessão inválidos', () => {
    expect(() => validarBriefing({ contatoId: ID, usuarioId: ID2, tipo: 'sms' })).toThrow(/Tipo/);
    expect(() => validarBriefing({ contatoId: 'x', usuarioId: ID2, tipo: 'call' })).toThrow(/Contato/);
    expect(() => validarBriefing({ contatoId: ID, usuarioId: undefined, tipo: 'call' })).toThrow(/Sessão/);
  });
});

describe('previsão de vendas', () => {
  it('converte AAAA-MM para o primeiro dia', () => {
    expect(mesParaPrimeiroDia('2026-02')).toBe('2026-02-01');
    expect(mesParaPrimeiroDia('2026-12')).toBe('2026-12-01');
  });
  it('recusa mês inválido', () => {
    for (const m of ['', '2026-13', '2026-00', '26-01', '2026-1', '2026-01-01']) {
      expect(() => mesParaPrimeiroDia(m)).toThrow(/mês válido/);
    }
  });
  it('só atualiza meses que têm previsão cadastrada', () => {
    const ok = validarAtualizacaoRealizado({ mes: '2026-11', usuarioId: ID, mesesComPrevisao: ['2026-11-01'] });
    expect(ok).toEqual({ mes: '2026-11-01', usuarioId: ID });
    expect(() =>
      validarAtualizacaoRealizado({ mes: '2026-10', usuarioId: ID, mesesComPrevisao: ['2026-11-01'] }),
    ).toThrow(/nada a atualizar/);
    expect(() =>
      validarAtualizacaoRealizado({ mes: '2026-11', usuarioId: null, mesesComPrevisao: ['2026-11-01'] }),
    ).toThrow(/Sessão/);
  });
});

describe('metas e SLA', () => {
  it('exige usuário logado e UUID', () => {
    expect(validarUsuarioMetas(ID)).toBe(ID);
    expect(() => validarUsuarioMetas(null)).toThrow(/Sessão/);
    expect(() => validarUsuarioMetas('abc')).toThrow(/inválido/);
  });
  it('valida o id da violação de SLA', () => {
    expect(validarResolucaoSla(ID)).toBe(ID);
    expect(() => validarResolucaoSla('')).toThrow(/SLA/);
  });
});
