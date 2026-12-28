import { describe, expect, it } from 'vitest';
import {
  CANAIS, META_MAXIMA, NIVEL_MAXIMO, XP_POR_CANAL,
  canaisEmFalta, descreverErroDesempenho, diasNoEstagio, faltaProximoNivel, limiarDoNivel,
  nivelDoXp, percentualDaMeta, progressoDoNivel, validarMetas, validarMotivoDesfecho,
  validarPergunta, validarPreferencias, xpPotencialDoDia, type Canal,
} from '@/lib/vendas/xp';

const metas = (v: Partial<Record<Canal, number>> = {}): Record<Canal, number> => ({
  calls: 30, emails: 20, meetings: 3, linkedin: 10, whatsapp: 15, ...v,
});
const zero = (): Record<Canal, number> => ({ calls: 0, emails: 0, meetings: 0, linkedin: 0, whatsapp: 0 });

describe('curva de nível', () => {
  // Mesmos pontos verificados no banco (teste T5 da migration 20261209174600).
  it('limiar segue 50*L*(L-1)', () => {
    expect(limiarDoNivel(1)).toBe(0);
    expect(limiarDoNivel(2)).toBe(100);
    expect(limiarDoNivel(3)).toBe(300);
    expect(limiarDoNivel(4)).toBe(600);
    expect(limiarDoNivel(5)).toBe(1000);
  });

  it('nível acompanha o XP acumulado', () => {
    expect(nivelDoXp(0)).toBe(1);
    expect(nivelDoXp(99)).toBe(1);
    expect(nivelDoXp(100)).toBe(2);
    expect(nivelDoXp(299)).toBe(2);
    expect(nivelDoXp(300)).toBe(3);
    expect(nivelDoXp(600)).toBe(4);
  });

  it('XP negativo ou inválido não derruba o nível abaixo de 1', () => {
    expect(nivelDoXp(-500)).toBe(1);
    expect(nivelDoXp(Number.NaN)).toBe(1);
  });

  it('respeita o teto de nível', () => {
    expect(nivelDoXp(10_000_000)).toBe(NIVEL_MAXIMO);
    expect(faltaProximoNivel(10_000_000)).toBe(0);
    expect(progressoDoNivel(10_000_000)).toBe(100);
  });

  it('falta e progresso dentro do nível', () => {
    expect(faltaProximoNivel(40)).toBe(60);
    expect(progressoDoNivel(40)).toBe(40);
    expect(faltaProximoNivel(300)).toBe(300);
    expect(progressoDoNivel(300)).toBe(0);
  });
});

describe('meta × realizado', () => {
  it('percentual da meta é limitado a 0–100', () => {
    expect(percentualDaMeta(0, 30)).toBe(0);
    expect(percentualDaMeta(15, 30)).toBe(50);
    expect(percentualDaMeta(60, 30)).toBe(100);
    expect(percentualDaMeta(-5, 30)).toBe(0);
  });

  it('meta zero conta como cumprida', () => {
    expect(percentualDaMeta(0, 0)).toBe(100);
  });

  it('canais em falta vêm do maior buraco para o menor', () => {
    const p = { metas: metas(), realizado: { calls: 10, emails: 20, meetings: 0, linkedin: 9, whatsapp: 15 } };
    expect(canaisEmFalta(p)).toEqual(['calls', 'meetings', 'linkedin']);
  });

  it('XP potencial do dia usa os pesos do gatilho do banco', () => {
    const p = { metas: metas({ calls: 2, emails: 0, meetings: 1, linkedin: 0, whatsapp: 0 }), realizado: zero() };
    expect(xpPotencialDoDia(p)).toBe(2 * XP_POR_CANAL.calls + XP_POR_CANAL.meetings);
  });

  it('não soma potencial quando a meta já foi batida', () => {
    const p = { metas: metas({ calls: 2, emails: 0, meetings: 0, linkedin: 0, whatsapp: 0 }), realizado: { ...zero(), calls: 5 } };
    expect(xpPotencialDoDia(p)).toBe(0);
  });
});

describe('validações', () => {
  it('aceita metas dentro da faixa', () => {
    expect(validarMetas(metas())).toBeNull();
    expect(validarMetas(zero())).toBeNull();
  });

  it('recusa meta negativa, acima do teto e fracionada', () => {
    expect(validarMetas(metas({ calls: -1 }))).toContain('negativa');
    expect(validarMetas(metas({ emails: META_MAXIMA + 1 }))).toContain(String(META_MAXIMA));
    expect(validarMetas(metas({ meetings: 1.5 }))).toContain('inteiro');
  });

  it('preferências só aceitam volume 0–1 e sons da lista', () => {
    expect(validarPreferencias(0.7, 'aplauso', 'sino')).toBeNull();
    expect(validarPreferencias(1.5, 'aplauso', 'sino')).toContain('volume');
    expect(validarPreferencias(0.5, 'buzina', 'sino')).toContain('celebração');
    expect(validarPreferencias(0.5, 'sino', 'buzina')).toContain('notificação');
  });

  it('motivo do desfecho e pergunta têm piso e teto', () => {
    expect(validarMotivoDesfecho('ok')).toContain('3 caracteres');
    expect(validarMotivoDesfecho('preço acima do orçamento')).toBeNull();
    expect(validarMotivoDesfecho('x'.repeat(501))).toContain('500');
    expect(validarPergunta('  ')).toContain('3 caracteres');
    expect(validarPergunta('Qual o prazo?')).toBeNull();
    expect(validarPergunta('x'.repeat(2001))).toContain('2000');
  });
});

describe('dias no estágio', () => {
  const agora = new Date('2026-12-09T12:00:00Z');

  it('estágio aberto conta até agora', () => {
    expect(diasNoEstagio({ entrouEm: '2026-12-04T12:00:00Z', saiuEm: null }, agora)).toBe(5);
  });

  it('estágio fechado conta entrada até saída', () => {
    expect(diasNoEstagio({ entrouEm: '2026-12-01T12:00:00Z', saiuEm: '2026-12-03T12:00:00Z' }, agora)).toBe(2);
  });

  it('data inválida ou invertida devolve 0', () => {
    expect(diasNoEstagio({ entrouEm: 'nada', saiuEm: null }, agora)).toBe(0);
    expect(diasNoEstagio({ entrouEm: '2026-12-09T12:00:00Z', saiuEm: '2026-12-01T12:00:00Z' }, agora)).toBe(0);
  });
});

describe('mensagem de erro', () => {
  it('avisa que o módulo não foi ativado, sem número de migration nem nome de schema', () => {
    for (const code of ['PGRST202', '42883', '42P01']) {
      const texto = descreverErroDesempenho({ code });
      expect(texto).toContain('não foi ativado');
      expect(texto).not.toMatch(/migration|_dormant|\d{14}/);
    }
  });

  it('traduz falta de vínculo e valor fora de faixa', () => {
    expect(descreverErroDesempenho({ code: '42501' })).toContain('vendedor');
    expect(descreverErroDesempenho({ code: '22023', message: 'volume deve ficar entre 0 e 1' })).toContain('volume');
  });

  it('cai na mensagem genérica quando não reconhece', () => {
    expect(descreverErroDesempenho(null)).toContain('desempenho');
  });
});

describe('canais', () => {
  it('são os cinco canais do enum activity_type que viraram coluna de activity_goals', () => {
    expect([...CANAIS]).toEqual(['calls', 'emails', 'meetings', 'linkedin', 'whatsapp']);
  });
});
