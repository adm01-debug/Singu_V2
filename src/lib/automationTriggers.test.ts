import { beforeEach, describe, expect, it, vi } from 'vitest';
import { supabase } from '@/integrations/supabase/client';
import { aoAtualizarContato, aoCriarInteracao } from './automationTriggers';

vi.mock('@/integrations/supabase/client', () => ({ supabase: { functions: { invoke: vi.fn() } } }));
vi.mock('@/lib/logger', () => ({ logger: { warn: vi.fn() } }));

const invoke = vi.mocked(supabase.functions.invoke);

describe('Gatilhos de automação disparados pela tela', () => {
  beforeEach(() => invoke.mockReset().mockResolvedValue({ data: {}, error: null }));

  it('envia o valor anterior só dos campos que mudaram', () => {
    aoAtualizarContato('c1', { relationship_stage: 'prospect', relationship_score: 40, tags: ['a'] },
      { relationship_stage: 'customer', relationship_score: 40, tags: ['a'] });
    expect(invoke).toHaveBeenCalledWith('automation-runner', {
      body: { contact_id: 'c1', event: { previous: { relationship_stage: 'prospect' }, interactionCreated: false } },
    });
  });

  it('não chama o motor sem mudança relevante nem sem o estado anterior', () => {
    aoAtualizarContato('c1', { relationship_stage: 'prospect' }, { relationship_stage: 'prospect' });
    aoAtualizarContato('c1', undefined, { relationship_stage: 'customer' });
    expect(invoke).not.toHaveBeenCalled();
  });

  it('interação nova avisa o motor', () => {
    aoCriarInteracao('c1');
    expect(invoke).toHaveBeenCalledWith('automation-runner', {
      body: { contact_id: 'c1', event: { interactionCreated: true } },
    });
  });
});
