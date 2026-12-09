import { describe, expect, it } from 'vitest';
import { estaAtrasada, ordenarTarefas, transicoesPermitidas, validarTarefa } from '../useSalesTasks';
import type { SalesTask } from '../useSalesTasks';

const base = {
  title: 'Ligar para o cliente', description: '', type: 'call', priority: 'medium',
  due: '2026-12-10', clientId: '', salespersonId: '',
} as const;

describe('tarefas de vendas', () => {
  it('título de 3 a 200 caracteres', () => {
    expect(validarTarefa({ ...base, title: 'ab' }, '2026-12-09')).toMatch(/ao menos 3/);
    expect(validarTarefa({ ...base, title: 'x'.repeat(201) }, '2026-12-09')).toMatch(/máximo 200/);
    expect(validarTarefa(base, '2026-12-09')).toBeNull();
  });
  it('descrição limitada e prazo não pode estar no passado', () => {
    expect(validarTarefa({ ...base, description: 'x'.repeat(2001) }, '2026-12-09')).toMatch(/máximo 2000/);
    expect(validarTarefa({ ...base, due: '2026-12-08' }, '2026-12-09')).toMatch(/hoje ou depois/);
    expect(validarTarefa({ ...base, due: '2026-12-09' }, '2026-12-09')).toBeNull();
    expect(validarTarefa({ ...base, due: '' }, '2026-12-09')).toBeNull();
  });
  it('transições: concluída/cancelada só reabrem como pendente', () => {
    expect(transicoesPermitidas('pending')).toContain('in_progress');
    expect(transicoesPermitidas('completed')).toEqual(['pending']);
    expect(transicoesPermitidas('cancelled')).toEqual(['pending']);
  });
  it('atraso só a partir do dia seguinte ao prazo', () => {
    const tarefa = { due_date: '2026-12-09T12:00:00', status: 'pending' } as Pick<SalesTask, 'due_date' | 'status'>;
    expect(estaAtrasada(tarefa, new Date(2026, 11, 9, 23, 59))).toBe(false);
    expect(estaAtrasada(tarefa, new Date(2026, 11, 9, 12, 0))).toBe(false);
    expect(estaAtrasada(tarefa, new Date(2026, 11, 10, 0, 0))).toBe(true);
    expect(estaAtrasada({ ...tarefa, status: 'completed' }, new Date(2027, 0, 1))).toBe(false);
    expect(estaAtrasada({ ...tarefa, status: 'cancelled' }, new Date(2027, 0, 1))).toBe(false);
    expect(estaAtrasada({ ...tarefa, due_date: null }, new Date(2027, 0, 1))).toBe(false);
    expect(estaAtrasada({ ...tarefa, due_date: 'nao-e-data' }, new Date(2027, 0, 1))).toBe(false);
  });
  it('ordena: abertas, prioridade, prazo mais próximo e sem prazo por último', () => {
    const t = (id: string, status: string, priority: string, due_date: string | null) => ({ id, status, priority, due_date }) as unknown as SalesTask;
    const lista = [
      t('concluida', 'completed', 'high', '2026-12-01'),
      t('baixa', 'pending', 'low', '2026-12-02'),
      t('alta-sem-prazo', 'pending', 'high', null),
      t('alta-prazo-longo', 'pending', 'high', '2026-12-20'),
      t('alta-prazo-curto', 'pending', 'high', '2026-12-12'),
    ];
    expect(ordenarTarefas(lista).map((x) => x.id)).toEqual([
      'alta-prazo-curto', 'alta-prazo-longo', 'alta-sem-prazo', 'baixa', 'concluida',
    ]);
  });
});
