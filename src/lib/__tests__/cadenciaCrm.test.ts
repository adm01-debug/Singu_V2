import { describe, expect, it } from 'vitest';
import {
  AUTOMACAO_CADENCIA,
  LIMITE_DIARIO_CADENCIA,
  executarCadenciasCrm,
} from '../../../supabase/functions/_shared/cadencia-crm';

type Linha = Record<string, unknown>;

/** Banco em memória com o subconjunto do cliente Supabase que o executor usa. */
function bancoFalso(tabelas: Record<string, Linha[]>) {
  const falhas: Record<string, string> = {};
  const from = (tabela: string) => {
    const linhas = (tabelas[tabela] ??= []);
    const filtros: Array<(l: Linha) => boolean> = [];
    let recente: string | null = null;
    const consulta = {
      select: () => consulta,
      order: (coluna: string, opcoes?: { ascending: boolean }) => {
        if (opcoes?.ascending === false) recente = coluna;
        return consulta;
      },
      eq: (coluna: string, valor: unknown) => {
        filtros.push((l) => l[coluna] === valor);
        return consulta;
      },
      is: (coluna: string, valor: unknown) => {
        filtros.push((l) => (l[coluna] ?? null) === valor);
        return consulta;
      },
      not: (coluna: string, _op: string, valor: unknown) => {
        filtros.push((l) => l[coluna] !== valor);
        return consulta;
      },
      like: (coluna: string, padrao: string) => {
        filtros.push((l) => String(l[coluna] ?? '').startsWith(padrao.replace(/%$/, '')));
        return consulta;
      },
      lt: (coluna: string, valor: string) => {
        filtros.push((l) => Date.parse(String(l[coluna])) < Date.parse(valor));
        return consulta;
      },
      range: async (de: number, ate: number) => {
        const data = linhas.filter((l) => filtros.every((f) => f(l)));
        if (recente) data.sort((a, b) => String(b[recente!]).localeCompare(String(a[recente!])));
        return { data: data.slice(de, ate + 1), error: null };
      },
      upsert: async (novas: Linha[]) => {
        if (falhas[tabela]) return { error: { message: falhas[tabela] } };
        for (const nova of novas) if (!linhas.some((l) => l.id === nova.id)) linhas.push(nova);
        return { error: null };
      },
    };
    return consulta;
  };
  return { db: { from }, tabelas, falhas };
}

const HOJE = new Date('2026-12-25T15:00:00Z');
const dias = (n: number, ref = HOJE) => new Date(ref.getTime() + n * 86_400_000);

const regra = (extra: Linha = {}): Linha => ({
  id: 'r1', user_id: 'u1', relationship_stage: 'customer', frequency_days: 7, priority: 'high',
  is_active: true,
  cadence_steps: [
    { type: 'call', delay_days: 0, content: 'Ligar' },
    { type: 'message', delay_days: 2, content: 'Mandar mensagem' },
  ],
  ...extra,
});

const contato = (id: string, semInteracaoHa: number, extra: Linha = {}): Linha => ({
  id, user_id: 'u1', relationship_stage: 'customer', first_name: 'Ana', last_name: id,
  company_id: null, last_interaction_at: dias(-semInteracaoHa).toISOString(),
  created_at: dias(-400).toISOString(), deleted_at: null, is_duplicate: false, ...extra,
});

describe('executor das cadências CRM', () => {
  it('cria tarefa interna só para quem passou do prazo no estágio da regra', async () => {
    const banco = bancoFalso({
      crm_cadence_rules: [regra()],
      contacts: [
        contato('atrasado', 8),
        contato('em-dia', 3),
        contato('outro-estagio', 30, { relationship_stage: 'prospect' }),
        contato('arquivado', 30, { deleted_at: HOJE.toISOString() }),
        contato('reprovada', 30, { companies: { ic_reprovada_em: HOJE.toISOString() } }),
      ],
    });

    await expect(executarCadenciasCrm(banco.db, HOJE)).resolves.toEqual({ regras: 1, tarefas: 1, erros: [] });
    expect(banco.tabelas.tasks).toEqual([expect.objectContaining({
      user_id: 'u1', contact_id: 'atrasado', title: 'Ligar — Ana atrasado', task_type: 'call',
      priority: 'high', status: 'pending', due_date: '2026-12-25',
    })]);
    expect(banco.tabelas.crm_automation_logs).toEqual([expect.objectContaining({
      id: banco.tabelas.tasks[0].id, automation_name: AUTOMACAO_CADENCIA, status: 'success',
    })]);
  });

  it('avança um passo por vez, sem repetir, e recomeça após nova interação', async () => {
    const banco = bancoFalso({ crm_cadence_rules: [regra()], contacts: [contato('c1', 8)] });
    const rodar = (quando: Date) => executarCadenciasCrm(banco.db, quando);
    const titulos = () => banco.tabelas.tasks.map((t) => t.task_type);

    await rodar(HOJE);
    await rodar(dias(1));
    expect(titulos()).toEqual(['call']);

    await rodar(dias(2));
    expect(titulos()).toEqual(['call', 'follow_up']);

    // Sequência concluída sem resposta: só volta depois da frequência.
    await rodar(dias(8));
    expect(titulos()).toHaveLength(2);
    await rodar(dias(9));
    expect(titulos()).toEqual(['call', 'follow_up', 'call']);

    // Interação nova zera o ciclo.
    banco.tabelas.contacts[0].last_interaction_at = dias(10).toISOString();
    await rodar(dias(12));
    expect(titulos()).toHaveLength(3);
    await rodar(dias(17));
    expect(titulos()).toEqual(['call', 'follow_up', 'call', 'call']);
  });

  it('respeita o teto diário por usuário', async () => {
    const banco = bancoFalso({
      crm_cadence_rules: [regra()],
      contacts: Array.from({ length: LIMITE_DIARIO_CADENCIA + 5 }, (_, i) => contato(`c${i}`, 8 + i)),
    });

    await executarCadenciasCrm(banco.db, HOJE);
    await executarCadenciasCrm(banco.db, new Date('2026-12-25T18:00:00Z'));
    expect(banco.tabelas.tasks).toHaveLength(LIMITE_DIARIO_CADENCIA);

    await executarCadenciasCrm(banco.db, dias(1));
    expect(banco.tabelas.tasks).toHaveLength(LIMITE_DIARIO_CADENCIA + 5);
  });

  it('não duplica a tarefa quando o histórico falhou na execução anterior', async () => {
    const banco = bancoFalso({ crm_cadence_rules: [regra()], contacts: [contato('c1', 8)] });
    banco.falhas.crm_automation_logs = 'indisponível';

    await expect(executarCadenciasCrm(banco.db, HOJE)).resolves.toMatchObject({
      tarefas: 0, erros: ['crm_automation_logs: indisponível'],
    });
    delete banco.falhas.crm_automation_logs;
    await executarCadenciasCrm(banco.db, dias(1));

    expect(banco.tabelas.tasks).toHaveLength(1);
    expect(banco.tabelas.crm_automation_logs).toHaveLength(1);
  });

  it('não trava a fila quando a retenção apaga o histórico', async () => {
    const banco = bancoFalso({
      crm_cadence_rules: [regra({ cadence_steps: [] })],
      contacts: [
        ...Array.from({ length: LIMITE_DIARIO_CADENCIA }, (_, i) => contato(`c${i}`, 100 + i)),
        contato('na-fila', 8),
      ],
    });
    await executarCadenciasCrm(banco.db, HOJE);
    banco.tabelas.crm_automation_logs.length = 0; // retenção de 90 dias

    await executarCadenciasCrm(banco.db, dias(91));
    expect(banco.tabelas.tasks).toHaveLength(2 * LIMITE_DIARIO_CADENCIA);
    expect(banco.tabelas.tasks.some((t) => t.contact_id === 'na-fila')).toBe(true);
  });

  it('mantém frequência maior que a retenção do histórico', async () => {
    const banco = bancoFalso({
      crm_cadence_rules: [regra({ frequency_days: 180, cadence_steps: [] })],
      contacts: [contato('c1', 200)],
    });
    await executarCadenciasCrm(banco.db, HOJE);
    banco.tabelas.crm_automation_logs.length = 0; // retenção de 90 dias

    await executarCadenciasCrm(banco.db, dias(91));
    expect(banco.tabelas.tasks).toHaveLength(1);
    expect(banco.tabelas.crm_automation_logs).toHaveLength(0);

    await executarCadenciasCrm(banco.db, dias(181));
    expect(banco.tabelas.tasks).toHaveLength(2);
  });

  it('regra sem passos ainda gera o follow-up da frequência', async () => {
    const banco = bancoFalso({ crm_cadence_rules: [regra({ cadence_steps: [] })], contacts: [contato('c1', 8)] });
    await executarCadenciasCrm(banco.db, HOJE);
    expect(banco.tabelas.tasks[0]).toMatchObject({ task_type: 'follow_up', title: 'Retomar contato — Ana c1' });
  });
});
