import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const ler = (nome: string) => readFileSync(resolve(__dirname, '../../supabase/migrations', nome), 'utf8');
const PAPEIS = ler('20261226200000_papeis_da_empresa_e_contato_em_varias_empresas.sql');
const LEADS = ler('20261231220000_entrada_de_leads.sql');
const CICLO = ler('20261231230000_ciclo_do_lead_com_champions.sql');
const CNPJ = ler('20261231210500_cnpj_unico_e_juncao_de_duplicadas.sql');
const partes = (sql: string) => {
  const i = sql.indexOf('-- DOWN MIGRATION');
  return { sobe: sql.slice(0, i), volta: sql.slice(i) };
};

describe('migrations de papéis e de CNPJ', () => {
  it.each([['papéis', PAPEIS], ['CNPJ', CNPJ], ['entrada de leads', LEADS], ['ciclo do lead', CICLO]])('%s: limita a espera por trava antes do primeiro comando e devolve o padrão no fim', (_nome, sql) => {
    const comandos = partes(sql).sobe.split('\n').filter((l) => /^(SET|RESET|CREATE|ALTER|DROP|INSERT|UPDATE|GRANT|REVOKE)\b/.test(l));
    expect(comandos[0]).toBe("SET lock_timeout TO '5s';");
    expect(comandos[comandos.length - 1]).toBe('RESET lock_timeout;');
  });

  it('a volta de papéis cita tudo o que foi retirado de entity_relationships', () => {
    const { sobe, volta } = partes(PAPEIS);
    const retiradas = [...sobe.matchAll(/DROP POLICY IF EXISTS "([^"]+)" ON public\.entity_relationships;/g)].map((m) => m[1]);
    expect(retiradas).toHaveLength(4);
    for (const nome of retiradas) expect(volta).toContain(`CREATE POLICY "${nome}" ON public.entity_relationships`);
    expect(sobe).toContain('REVOKE DELETE ON TABLE public.entity_relationships FROM authenticated;');
    expect(volta).toContain('GRANT DELETE ON TABLE public.entity_relationships TO authenticated;');
    expect(sobe).toContain('DROP CONSTRAINT IF EXISTS entity_relationships_unique');
    expect(volta).toContain('ADD CONSTRAINT entity_relationships_unique UNIQUE (from_type, from_id, to_type, to_id, role)');
    expect(volta).toContain('validate_entity_relationship');
  });
});
