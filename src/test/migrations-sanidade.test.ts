import { describe, expect, it } from 'vitest';
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

// Migration repetida (mesmo conteúdo ou mesma versão) deixa a ordem de aplicação
// indefinida e o histórico do banco divergente do repositório.
const PASTA = resolve(__dirname, '../../supabase/migrations');

// Pares idênticos que já existiam. Esta lista SÓ PODE ENCOLHER: não acrescente par
// novo; corrija a migration antes de ela entrar.
const CONTEUDO_REPETIDO_ACEITO = [
  ['20261013000821_merge_records_atomically.sql', '20261013033431_merge_records_atomically.sql'],
  [
    '20261209122000_remove_duplicate_index_health_snapshots.sql',
    '20261209170100_remove_duplicate_index_health_snapshots.sql',
  ],
  [
    '20261209171000_habilita_compartilhamento_de_contato.sql',
    '20261209173000_habilita_compartilhamento_de_contato.sql',
  ],
  [
    '20261209181000_historico_de_entidade_le_o_log_vivo.sql',
    '20261209183000_historico_de_entidade_le_o_log_vivo.sql',
  ],
  [
    '20261216240000_alinha_estrutura_com_a_producao.sql',
    '20261217190000_alinha_estrutura_com_a_producao.sql',
  ],
];

const arquivos = readdirSync(PASTA)
  .filter((nome) => nome.endsWith('.sql'))
  .sort();

function gruposRepetidos(chave: (nome: string) => string): string[][] {
  const grupos = new Map<string, string[]>();
  for (const nome of arquivos) {
    const k = chave(nome);
    grupos.set(k, [...(grupos.get(k) ?? []), nome]);
  }
  return [...grupos.values()]
    .filter((grupo) => grupo.length > 1)
    .sort((a, b) => a[0].localeCompare(b[0]));
}

describe('supabase/migrations', () => {
  it('só repete conteúdo nos pares já aceitos (e a lista não guarda par que sumiu)', () => {
    const repetidos = gruposRepetidos((nome) =>
      createHash('sha256').update(readFileSync(join(PASTA, nome))).digest('hex'),
    );
    expect(repetidos).toEqual(CONTEUDO_REPETIDO_ACEITO);
  });

  it('não tem duas migrations com a mesma versão', () => {
    expect(gruposRepetidos((nome) => nome.split('_')[0])).toEqual([]);
  });
});
