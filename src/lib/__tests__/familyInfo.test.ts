import { describe, expect, it } from 'vitest';
import { conjugeEFilhos, formatFamilyInfo, lerEdicaoFicha360, modeloFamiliaFicha360, parseFamilyInfo } from '../familyInfo';

describe('parseFamilyInfo / formatFamilyInfo — leitura tolerante', () => {
  it('texto livre continua texto', () => {
    expect(parseFamilyInfo('Casado com Maria')).toEqual({ texto: 'Casado com Maria', filhos: [] });
    expect(formatFamilyInfo('Casado com Maria')).toBe('Casado com Maria');
  });

  it('JSON antigo da Ficha 360 {spouse, children} fica legível', () => {
    expect(formatFamilyInfo('{"spouse":"Maria","children":["Pedro","Ana"]}')).toBe('Cônjuge: Maria · Filhos: Pedro, Ana');
  });

  it('JSON da importação {nome_mae, nome_pai} fica legível', () => {
    expect(formatFamilyInfo('{"nome_mae":"Rosa","nome_pai":"José"}')).toBe('Mãe: Rosa · Pai: José');
  });

  it('chave desconhecida não some e texto que parece JSON mas não é fica como está', () => {
    expect(formatFamilyInfo('{"nome_mae":"Rosa","avo":"Lia"}')).toBe('Mãe: Rosa · avo: Lia');
    expect(formatFamilyInfo('{quebrado')).toBe('{quebrado');
    expect(formatFamilyInfo(null)).toBe('');
  });
});

describe('modelo do card Dados Pessoais', () => {
  it('cônjuge e filhos vêm de contact_relatives e levam o texto livre em observacao', () => {
    const modelo = modeloFamiliaFicha360('Gosta de viajar', [
      { name: 'Maria', relationship_type: 'conjuge' },
      { name: 'Pedro', relationship_type: 'filho' },
      { name: 'Ana', relationship_type: 'filha' },
      { name: 'Rosa', relationship_type: 'mae' },
    ]);
    expect(JSON.parse(modelo!)).toEqual({ spouse: 'Maria', children: ['Pedro', 'Ana'], observacao: 'Gosta de viajar' });
    expect(formatFamilyInfo(modelo)).toBe('Cônjuge: Maria · Filhos: Pedro, Ana · Gosta de viajar');
  });

  it('sem parentes usa o JSON antigo e, sem nada, devolve o original', () => {
    expect(JSON.parse(modeloFamiliaFicha360('{"spouse":"Lia","children":[]}', [])!)).toEqual({ spouse: 'Lia', children: [] });
    expect(modeloFamiliaFicha360('Solteiro', null)).toBe('Solteiro');
    expect(modeloFamiliaFicha360('{"nome_mae":"Rosa"}', [])).toBe('{"nome_mae":"Rosa"}');
  });

  it('lerEdicaoFicha360 só reconhece o formato do card', () => {
    expect(lerEdicaoFicha360('{"spouse":"Maria","children":["Pedro","Pedro",""]}')).toEqual({ conjuge: 'Maria', filhos: ['Pedro'] });
    expect(lerEdicaoFicha360('Casado')).toBeNull();
    expect(lerEdicaoFicha360('{"nome_mae":"Rosa"}')).toBeNull();
    expect(lerEdicaoFicha360(undefined)).toBeNull();
  });

  it('conjugeEFilhos ignora nome vazio e outros parentescos', () => {
    expect(conjugeEFilhos([{ name: '', relationship_type: 'conjuge' }, { name: 'Bia', relationship_type: 'irma' }])).toEqual({ conjuge: '', filhos: [] });
  });
});
