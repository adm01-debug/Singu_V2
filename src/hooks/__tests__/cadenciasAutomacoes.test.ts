import { describe, expect, it, vi } from 'vitest';

vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: vi.fn(), from: vi.fn() } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: null }) }));

import type { CreateRuleData } from '@/hooks/useAutomationRules';
import {
  ErroDeRegra,
  datetimeLocalParaIso,
  encontrarInscricao,
  montarCadencia,
  montarEventoWorkflow,
  montarRegraAutomacao,
  montarTarefaAgendada,
  parseAtrasoDias,
  parsePayloadJson,
  validarCondicao,
  validarInscricao,
  type CadenciaRascunho,
} from '@/hooks/cadenciasAutomacoesRegras';
import { lerPassos } from '@/hooks/useCadenciasAutomacoes';

const USER = 'u-1';
const EMPRESA = 'e-1';

const cadenciaOk: CadenciaRascunho = {
  nome: '  Reativação  ',
  descricao: '',
  segmento: ' Indústria ',
  passos: [
    { canal: 'whatsapp', titulo: 'Primeiro contato', atrasoDias: '0' },
    { canal: 'email', titulo: 'Enviar material', atrasoDias: '3' },
  ],
};

describe('montarCadencia', () => {
  it('monta o payload com as duas chaves de atraso (day e delay_days)', () => {
    const p = montarCadencia(cadenciaOk);
    expect(p.p_name).toBe('Reativação');
    expect(p.p_target_segment).toBe('Indústria');
    expect(p.p_description).toBe('');
    expect(p.p_steps).toEqual([
      { order: 1, channel: 'whatsapp', title: 'Primeiro contato', delay_days: 0, day: 0 },
      { order: 2, channel: 'email', title: 'Enviar material', delay_days: 3, day: 3 },
    ]);
  });

  it('omite o segmento quando vazio', () => {
    expect('p_target_segment' in montarCadencia({ ...cadenciaOk, segmento: '  ' })).toBe(false);
  });

  it('aceita os limites: nome com 3 e 100 caracteres, 1 e 30 passos, espera 0 e 365', () => {
    expect(() => montarCadencia({ ...cadenciaOk, nome: 'abc' })).not.toThrow();
    expect(() => montarCadencia({ ...cadenciaOk, nome: 'a'.repeat(100) })).not.toThrow();
    const passo = { canal: 'call', titulo: 'Ligar', atrasoDias: '365' };
    expect(() => montarCadencia({ ...cadenciaOk, passos: [passo] })).not.toThrow();
    expect(() => montarCadencia({ ...cadenciaOk, passos: Array(30).fill(passo) })).not.toThrow();
  });

  it.each([
    ['nome curto', { nome: 'ab' }],
    ['nome longo', { nome: 'a'.repeat(101) }],
    ['descrição longa', { descricao: 'a'.repeat(501) }],
    ['segmento longo', { segmento: 'a'.repeat(61) }],
    ['sem passos', { passos: [] }],
    ['passos demais', { passos: Array(31).fill({ canal: 'call', titulo: 'Ligar', atrasoDias: '1' }) }],
    ['canal inválido', { passos: [{ canal: 'pombo', titulo: 'Ligar', atrasoDias: '1' }] }],
    ['título curto', { passos: [{ canal: 'call', titulo: 'ab', atrasoDias: '1' }] }],
    ['espera negativa', { passos: [{ canal: 'call', titulo: 'Ligar', atrasoDias: '-1' }] }],
    ['espera decimal', { passos: [{ canal: 'call', titulo: 'Ligar', atrasoDias: '1.5' }] }],
    ['espera acima de 365', { passos: [{ canal: 'call', titulo: 'Ligar', atrasoDias: '366' }] }],
  ])('recusa %s', (_nome, parcial) => {
    expect(() => montarCadencia({ ...cadenciaOk, ...parcial })).toThrow(ErroDeRegra);
  });
});

describe('parseAtrasoDias', () => {
  it('vazio vira 0 e texto inválido vira NaN', () => {
    expect(parseAtrasoDias('')).toBe(0);
    expect(parseAtrasoDias(' 7 ')).toBe(7);
    expect(parseAtrasoDias('1e3')).toBeNaN();
    expect(parseAtrasoDias('-2')).toBeNaN();
  });
});

describe('validarInscricao', () => {
  const base = { cadenciaId: 'c-1', empresaId: EMPRESA, contatoId: '', userId: USER, cadenciaAtiva: true };

  it('monta o payload e só inclui o contato quando informado', () => {
    expect(validarInscricao(base)).toEqual({ p_cadence_id: 'c-1', p_company_id: EMPRESA, p_user_id: USER });
    expect(validarInscricao({ ...base, contatoId: 'ct-1' }).p_contact_id).toBe('ct-1');
  });

  it('recusa sem sessão, sem empresa, sem cadência ou cadência inativa', () => {
    expect(() => validarInscricao({ ...base, userId: undefined })).toThrow(ErroDeRegra);
    expect(() => validarInscricao({ ...base, empresaId: '' })).toThrow(ErroDeRegra);
    expect(() => validarInscricao({ ...base, cadenciaId: '' })).toThrow(ErroDeRegra);
    expect(() => validarInscricao({ ...base, cadenciaAtiva: false })).toThrow(/desativada/);
  });

  it('encontra inscrição existente pelo par cadência + empresa', () => {
    const lista = [{ cadence_id: 'c-1', company_id: EMPRESA, status: 'paused', current_step: 2 }];
    expect(encontrarInscricao(lista, 'c-1', EMPRESA)?.status).toBe('paused');
    expect(encontrarInscricao(lista, 'c-2', EMPRESA)).toBeUndefined();
  });
});

describe('montarRegraAutomacao', () => {
  const regra: CreateRuleData = {
    name: ' Alerta de inatividade ',
    description: null,
    trigger_type: 'no_contact_days',
    trigger_config: { min_days: 14 },
    conditions: [{ field: 'relationship_score', operator: 'gt', value: 50 }],
    actions: [{ type: 'create_alert', config: { title: 'Ligar' } }],
  };

  it('monta o payload completo', () => {
    const p = montarRegraAutomacao(regra, USER);
    expect(p.p_name).toBe('Alerta de inatividade');
    expect(p.p_user_id).toBe(USER);
    expect('p_description' in p).toBe(false);
    expect(p.p_trigger_config).toEqual({ min_days: 14 });
  });

  it('exige sessão, nome, gatilho conhecido e ao menos uma ação', () => {
    expect(() => montarRegraAutomacao(regra, undefined)).toThrow(ErroDeRegra);
    expect(() => montarRegraAutomacao({ ...regra, name: 'ab' }, USER)).toThrow(ErroDeRegra);
    expect(() => montarRegraAutomacao({ ...regra, trigger_type: 'inventado' as never }, USER)).toThrow(/gatilho/);
    expect(() => montarRegraAutomacao({ ...regra, actions: [] }, USER)).toThrow(/ação/);
  });

  it('no_contact_days exige min_days inteiro entre 1 e 365', () => {
    for (const min_days of [0, 366, 1.5, 'x']) {
      expect(() => montarRegraAutomacao({ ...regra, trigger_config: { min_days } }, USER)).toThrow(ErroDeRegra);
    }
    expect(() => montarRegraAutomacao({ ...regra, trigger_config: { min_days: 1 } }, USER)).not.toThrow();
    expect(() => montarRegraAutomacao({ ...regra, trigger_config: { min_days: 365 } }, USER)).not.toThrow();
  });

  it('exige a configuração de cada tipo de ação', () => {
    const com = (type: CreateRuleData['actions'][number]['type'], config: Record<string, unknown>) =>
      () => montarRegraAutomacao({ ...regra, actions: [{ type, config }] }, USER);
    expect(com('create_alert', { title: ' ' })).toThrow(/título/);
    expect(com('update_stage', {})).toThrow(/estágio/);
    expect(com('add_tag', {})).toThrow(/tag/);
    expect(com('send_notification', {})).toThrow(/mensagem/);
    expect(com('update_score', { delta: 0 })).toThrow(/score/);
    expect(com('update_score', { delta: 101 })).toThrow(/score/);
    expect(com('update_score', { delta: -10 })).not.toThrow();
  });

  it('valida condições: valor obrigatório e numérico nos operadores de comparação', () => {
    expect(() => validarCondicao({ field: 'tags', operator: 'contains', value: '' }, 0)).toThrow(/valor/);
    expect(() => validarCondicao({ field: 'relationship_score', operator: 'gt', value: 'alto' }, 0)).toThrow(/numérico/);
    expect(() => validarCondicao({ field: 'tags', operator: 'contains', value: 'vip' }, 0)).not.toThrow();
    expect(() => validarCondicao({ field: '', operator: 'eq', value: 1 }, 0)).toThrow(/campo/);
  });
});

describe('parsePayloadJson', () => {
  it('vazio vira objeto; recusa JSON inválido, array e primitivo', () => {
    expect(parsePayloadJson('  ')).toEqual({});
    expect(parsePayloadJson('{"a":1}')).toEqual({ a: 1 });
    expect(() => parsePayloadJson('{a')).toThrow(/JSON/);
    expect(() => parsePayloadJson('[1]')).toThrow(/objeto/);
    expect(() => parsePayloadJson('3')).toThrow(/objeto/);
    expect(() => parsePayloadJson('null')).toThrow(/objeto/);
    expect(() => parsePayloadJson(`{"a":"${'x'.repeat(4000)}"}`)).toThrow(/passam/);
  });
});

describe('montarEventoWorkflow', () => {
  const base = { tipo: ' Proposta_Enviada ', empresaId: EMPRESA, payload: '', userId: USER };

  it('normaliza o tipo e fixa entity_type em company', () => {
    expect(montarEventoWorkflow(base)).toEqual({
      p_event_type: 'proposta_enviada',
      p_entity_type: 'company',
      p_entity_id: EMPRESA,
      p_payload: {},
      p_user_id: USER,
    });
  });

  it('recusa sem sessão, sem empresa, tipo curto/longo ou com caracteres inválidos', () => {
    expect(() => montarEventoWorkflow({ ...base, userId: undefined })).toThrow(ErroDeRegra);
    expect(() => montarEventoWorkflow({ ...base, empresaId: '' })).toThrow(ErroDeRegra);
    expect(() => montarEventoWorkflow({ ...base, tipo: 'ab' })).toThrow(ErroDeRegra);
    expect(() => montarEventoWorkflow({ ...base, tipo: 'a'.repeat(61) })).toThrow(ErroDeRegra);
    expect(() => montarEventoWorkflow({ ...base, tipo: 'com espaço' })).toThrow(/minúsculas/);
    expect(() => montarEventoWorkflow({ ...base, tipo: '1abc' })).toThrow(ErroDeRegra);
  });
});

describe('montarTarefaAgendada', () => {
  const agora = new Date('2026-12-09T12:00:00');
  const base = { empresaId: EMPRESA, tipo: 'Follow_Up', quando: '2026-12-10T09:30', payload: '', userId: USER };

  it('converte datetime-local (hora local) para ISO e normaliza o tipo', () => {
    const p = montarTarefaAgendada(base, agora);
    expect(p.p_task_type).toBe('follow_up');
    expect(p.p_scheduled_for).toBe(new Date('2026-12-10T09:30').toISOString());
    expect(p.p_payload).toEqual({});
  });

  it('recusa data passada, no limite de 1 minuto e acima de 730 dias', () => {
    expect(() => montarTarefaAgendada({ ...base, quando: '2026-12-09T11:00' }, agora)).toThrow(/futuro/);
    expect(() => montarTarefaAgendada({ ...base, quando: '2026-12-09T12:00' }, agora)).toThrow(/futuro/);
    expect(() => montarTarefaAgendada({ ...base, quando: '2026-12-09T12:01' }, agora)).not.toThrow();
    expect(() => montarTarefaAgendada({ ...base, quando: '2029-01-01T09:00' }, agora)).toThrow(/dias/);
  });

  it('recusa data vazia/mal formada, sem sessão, sem empresa e tipo inválido', () => {
    expect(() => montarTarefaAgendada({ ...base, quando: '' }, agora)).toThrow(/data/);
    expect(() => montarTarefaAgendada({ ...base, quando: '10/12/2026' }, agora)).toThrow(/data/);
    expect(() => montarTarefaAgendada({ ...base, userId: undefined }, agora)).toThrow(ErroDeRegra);
    expect(() => montarTarefaAgendada({ ...base, empresaId: '' }, agora)).toThrow(ErroDeRegra);
    expect(() => montarTarefaAgendada({ ...base, tipo: 'Tarefa nova' }, agora)).toThrow(/minúsculas/);
    expect(() => montarTarefaAgendada({ ...base, payload: '[1]' }, agora)).toThrow(/objeto/);
  });
});

describe('datetimeLocalParaIso', () => {
  it('rejeita formatos inválidos e datas impossíveis', () => {
    expect(datetimeLocalParaIso('2026-12-10T09:30')).toBe(new Date('2026-12-10T09:30').toISOString());
    expect(datetimeLocalParaIso('2026-12-10')).toBeNull();
    expect(datetimeLocalParaIso('2026-13-45T25:00')).toBeNull();
  });
});

describe('lerPassos', () => {
  it('lê delay_days, cai para day e ignora lixo', () => {
    expect(lerPassos(null)).toEqual([]);
    expect(lerPassos([null, 3])).toEqual([]);
    const [a, b] = lerPassos([{ channel: 'email', title: 'x', day: 4 }, { delay_days: 2 }]);
    expect(a.delay_days).toBe(4);
    expect(b).toMatchObject({ channel: 'note', title: 'Passo 2', delay_days: 2 });
  });
});
