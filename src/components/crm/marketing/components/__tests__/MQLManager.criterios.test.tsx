import { describe, it, expect, vi } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { MQLManager } from '@/components/crm/marketing/components/MQLManager';
import type { MQLCriteria } from '@/hooks/useMQL';

/**
 * REV-005: `useMQLCriteria` já tinha `upsert`/`remove`, mas nenhuma tela os
 * chamava — o MQLManager era somente leitura e `mql_criteria` ficava vazia,
 * então o cron `mql-evaluator` (que filtra `is_active = true`) rodava sobre
 * zero e o topo do funil nunca enchia.
 */
const criterio: MQLCriteria = {
  id: 'c-1',
  user_id: 'u-1',
  name: 'Lead quente',
  description: null,
  conditions: { min_score: 70 },
  is_active: true,
  auto_handoff: false,
  handoff_to_role: 'sdr',
  priority: 5,
  created_at: '2026-12-01T00:00:00Z',
};

const montar = (criteria: MQLCriteria[], handlers: { onSaveCriteria?: ReturnType<typeof vi.fn>; onRemoveCriteria?: ReturnType<typeof vi.fn> } = {}) => {
  const onSaveCriteria = handlers.onSaveCriteria ?? vi.fn();
  const onRemoveCriteria = handlers.onRemoveCriteria ?? vi.fn();
  render(
    <MQLManager
      criteria={criteria}
      classifications={[]}
      onHandoff={vi.fn()}
      onSaveCriteria={onSaveCriteria}
      onRemoveCriteria={onRemoveCriteria}
    />,
  );
  return { onSaveCriteria, onRemoveCriteria };
};

describe('MQLManager — critérios', () => {
  it('oferece criar o primeiro critério quando a lista está vazia', () => {
    montar([]);
    expect(screen.getByText('Criar o primeiro critério')).toBeInTheDocument();
  });

  it('salva um critério novo com o score mínimo digitado', () => {
    const { onSaveCriteria } = montar([]);
    fireEvent.click(screen.getByText('Criar o primeiro critério'));

    fireEvent.change(screen.getByLabelText('Nome'), { target: { value: '  Inbound quente  ' } });
    fireEvent.change(screen.getByLabelText('Score mínimo'), { target: { value: '80' } });
    fireEvent.click(screen.getByText('Salvar critério'));

    expect(onSaveCriteria).toHaveBeenCalledWith(expect.objectContaining({
      name: 'Inbound quente',
      conditions: { min_score: 80 },
      is_active: true,
    }));
  });

  it('não salva sem nome', () => {
    const { onSaveCriteria } = montar([]);
    fireEvent.click(screen.getByText('Criar o primeiro critério'));
    expect(screen.getByText('Salvar critério')).toBeDisabled();
    fireEvent.click(screen.getByText('Salvar critério'));
    expect(onSaveCriteria).not.toHaveBeenCalled();
  });

  it('carrega o critério existente na edição e mantém o id', () => {
    const { onSaveCriteria } = montar([criterio]);
    fireEvent.click(screen.getByLabelText('Editar Lead quente'));

    expect(screen.getByLabelText('Nome')).toHaveValue('Lead quente');
    expect(screen.getByLabelText('Score mínimo')).toHaveValue(70);

    fireEvent.change(screen.getByLabelText('Score mínimo'), { target: { value: '90' } });
    fireEvent.click(screen.getByText('Salvar critério'));

    expect(onSaveCriteria).toHaveBeenCalledWith(expect.objectContaining({
      id: 'c-1',
      conditions: { min_score: 90 },
    }));
  });

  it('remove o critério pelo id', () => {
    const { onRemoveCriteria } = montar([criterio]);
    fireEvent.click(screen.getByLabelText('Remover Lead quente'));
    expect(onRemoveCriteria).toHaveBeenCalledWith('c-1');
  });
});
