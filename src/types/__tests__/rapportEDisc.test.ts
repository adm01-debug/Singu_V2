import { describe, expect, it } from 'vitest';
import {
  NIVEIS_RAPPORT, nivelDeRapport, scoreDeRapport, subNiveisPreenchidos,
} from '@/types/rapport';
import {
  METODOS_DISC_VENDEDOR, distanciaEntrePerfis, leituraDaDistancia,
  scoresEstaoPreenchidos, scoresParaRegistro,
} from '@/types/discVendedor';
import { perfisDosScores } from '@/types/relacionamento';

describe('score de rapport', () => {
  it('é a média das quatro partes, para o total não contradizer o detalhe', () => {
    expect(scoreDeRapport({ trust: 80, comfort: 60, engagement: 40, understanding: 20 })).toBe(50);
  });

  it('arredonda', () => {
    expect(scoreDeRapport({ trust: 70, comfort: 70, engagement: 70, understanding: 71 })).toBe(70);
  });

  it('quatro em zero é formulário em branco, não medição', () => {
    expect(subNiveisPreenchidos({ trust: 0, comfort: 0, engagement: 0, understanding: 0 })).toBe(false);
    expect(subNiveisPreenchidos({ trust: 0, comfort: 0, engagement: 0, understanding: 5 })).toBe(true);
  });
});

describe('nível de rapport', () => {
  it('produz só os quatro valores que a view vw_rapport_points sabe traduzir', () => {
    for (let score = 0; score <= 100; score += 1) {
      expect(NIVEIS_RAPPORT).toContain(nivelDeRapport(score));
    }
  });

  it('respeita as faixas nas bordas', () => {
    expect(nivelDeRapport(100)).toBe('excellent');
    expect(nivelDeRapport(80)).toBe('excellent');
    expect(nivelDeRapport(79)).toBe('good');
    expect(nivelDeRapport(60)).toBe('good');
    expect(nivelDeRapport(59)).toBe('developing');
    expect(nivelDeRapport(40)).toBe('developing');
    expect(nivelDeRapport(39)).toBe('weak');
    expect(nivelDeRapport(0)).toBe('weak');
  });
});

describe('DISC do vendedor', () => {
  it('a letra derivada dos scores usa a mesma função do DISC do contato', () => {
    const scores = { d: 80, i: 20, s: 10, c: 10 };
    expect(perfisDosScores(scoresParaRegistro(scores))).toEqual({
      primario: 'D', secundario: 'I', combinado: 'DI',
    });
  });

  it('o método aceito é o da tabela do vendedor, não o do contato', () => {
    // CHECK user_disc_profile_assessment_method_check
    expect(METODOS_DISC_VENDEDOR).toEqual([
      'questionnaire', 'self_reported', 'manager_assigned', 'imported',
    ]);
    // 'ai_analysis' e 'hybrid' valem para disc_assessments e violariam este CHECK
    expect(METODOS_DISC_VENDEDOR).not.toContain('ai_analysis');
    expect(METODOS_DISC_VENDEDOR).not.toContain('hybrid');
    expect(METODOS_DISC_VENDEDOR).not.toContain('manual');
  });

  it('tudo em zero não é medição', () => {
    expect(scoresEstaoPreenchidos({ d: 0, i: 0, s: 0, c: 0 })).toBe(false);
    expect(scoresEstaoPreenchidos({ d: 1, i: 0, s: 0, c: 0 })).toBe(true);
  });
});

describe('distância entre perfis', () => {
  it('perfis iguais dão zero', () => {
    const p = { d: 70, i: 20, s: 5, c: 5 };
    expect(distanciaEntrePerfis(p, p)).toBe(0);
  });

  it('distingue dois "D" que a letra sozinha igualaria', () => {
    const contato = { d: 80, i: 10, s: 5, c: 5 };
    const extremo = { d: 80, i: 10, s: 5, c: 5 };
    const equilibrado = { d: 35, i: 34, s: 33, c: 30 };
    expect(distanciaEntrePerfis(extremo, contato)).toBe(0);
    expect(distanciaEntrePerfis(equilibrado, contato)).toBeGreaterThan(20);
  });

  it('sem medida devolve null, não zero — não ter dado não é ser idêntico', () => {
    expect(distanciaEntrePerfis(null, { d: 1, i: 1, s: 1, c: 1 })).toBeNull();
    expect(distanciaEntrePerfis({ d: 1, i: 1, s: 1, c: 1 }, null)).toBeNull();
  });

  it('a leitura acompanha a distância e não promete nada sem medida', () => {
    expect(leituraDaDistancia(null)).toBeNull();
    expect(leituraDaDistancia(0)).toMatch(/parecidos/);
    expect(leituraDaDistancia(30)).toMatch(/próximos/);
    expect(leituraDaDistancia(50)).toMatch(/diferentes/);
    expect(leituraDaDistancia(80)).toMatch(/opostos/);
  });
});
