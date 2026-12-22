// FNC-012: a busca da trilha de auditoria precisa rodar no servidor. O painel
// baixava 400 linhas e filtrava no navegador, entao registro antigo nao aparecia.
import { describe, it, expect, vi, beforeEach } from 'vitest';

type Resposta = { data: unknown[]; error: null };

const consultas: Array<{ tabela: string; coluna?: string; valor?: unknown; tipo: string }> = [];
const registrosPorTabela: Record<string, Record<string, unknown>[]> = {};

function criarBuilder(tabela: string) {
  const estado: { coluna: string | null; selecao: string | null } = { coluna: null, selecao: null };
  const builder: Record<string, unknown> = {
    select(selecao: string) {
      estado.selecao = selecao;
      return builder;
    },
    order() { return builder; },
    limit() { return builder; },
    gte() { return builder; },
    eq() { return builder; },
    in(coluna: string, valores: unknown[]) {
      consultas.push({ tabela, coluna, valor: valores, tipo: 'in' });
      return builder;
    },
    ilike(coluna: string, valor: string) {
      estado.coluna = coluna;
      consultas.push({ tabela, coluna, valor, tipo: 'ilike' });
      return builder;
    },
    then(resolver: (r: Resposta) => unknown) {
      const linhas = registrosPorTabela[tabela] ?? [];
      let filtradas = linhas;
      const ultima = consultas.filter((c) => c.tabela === tabela).pop();
      if (ultima?.tipo === 'ilike' && ultima.coluna) {
        const termo = String(ultima.valor).replaceAll('%', '').toLowerCase();
        filtradas = linhas.filter((l) => JSON.stringify(l[ultima.coluna as string] ?? {}).toLowerCase().includes(termo));
      }
      return Promise.resolve(resolver({ data: filtradas, error: null }));
    },
  };
  return builder;
}

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: (t: string) => criarBuilder(t) },
}));

import { carregarEntradasAuditoria } from '@/lib/admin-audit-trail';

describe('carregarEntradasAuditoria', () => {
  beforeEach(() => {
    consultas.length = 0;
    registrosPorTabela.audit_log = [
      { id: 'a1', entity_type: 'contacts', entity_id: 'c1', action: 'UPDATE', old_data: { nome: 'Ana' }, new_data: { email: 'ana@acme.com' }, user_id: 'u1', created_at: '2026-12-01T10:00:00Z' },
      { id: 'a2', entity_type: 'companies', entity_id: 'e1', action: 'INSERT', old_data: null, new_data: { razao_social: 'Beta' }, user_id: 'u1', created_at: '2026-12-02T10:00:00Z' },
    ];
    registrosPorTabela.contact_relatives_audit = [];
    registrosPorTabela.contact_cadence_audit = [];
    registrosPorTabela.interactions_audit = [];
    registrosPorTabela.sync_log = [];
  });

  it('busca o termo no servidor em old_data e new_data', async () => {
    await carregarEntradasAuditoria({ entityFilter: 'all', actionFilter: 'all', periodFilter: '90', termo: 'acme' });

    const buscas = consultas.filter((c) => c.tabela === 'audit_log' && c.tipo === 'ilike');
    expect(buscas.map((c) => c.coluna).sort()).toEqual(['new_data', 'old_data']);
    expect(buscas.every((c) => c.valor === '%acme%')).toBe(true);
    expect(consultas.some((c) => c.tabela === 'audit_log' && c.tipo === 'in')).toBe(true);
  });

  it('devolve apenas os registros que casam com o termo, inclusive os antigos', async () => {
    const entradas = await carregarEntradasAuditoria({ entityFilter: 'all', actionFilter: 'all', periodFilter: 'all', termo: 'acme' });
    expect(entradas.map((e) => e.id)).toEqual(['a1']);
  });

  it('sem termo continua usando apenas a consulta paginada normal', async () => {
    await carregarEntradasAuditoria({ entityFilter: 'all', actionFilter: 'all', periodFilter: '30' });
    expect(consultas.filter((c) => c.tipo === 'ilike')).toHaveLength(0);
  });

  it('respeita o filtro de entidade no resultado da busca', async () => {
    const entradas = await carregarEntradasAuditoria({ entityFilter: 'companies', actionFilter: 'all', periodFilter: 'all', termo: 'acme' });
    expect(entradas).toHaveLength(0);
  });
});
