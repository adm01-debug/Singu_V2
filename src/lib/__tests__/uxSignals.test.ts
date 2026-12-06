import { describe, it, expect, vi, beforeEach } from 'vitest';

type LinhaUx = Record<string, unknown>;
const insertMock = vi.fn((_linhas: LinhaUx[]) => Promise.resolve({ error: null }));
const fromMock = vi.fn((_t: string) => ({ insert: insertMock }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: (t: string) => fromMock(t) },
}));

const previewMock = vi.fn(() => false);
vi.mock('@/lib/logger', () => ({ isPreviewLocal: () => previewMock() }));

import { registrarSinalUx, resumirTermoBusca, seletorEstavel, UX_SIGNAL_LEVEL } from '@/lib/uxSignals';

describe('uxSignals', () => {
  beforeEach(() => {
    insertMock.mockClear();
    fromMock.mockClear();
    previewMock.mockReturnValue(false);
  });

  it('resume a busca sem expor o termo digitado', () => {
    const r = resumirTermoBusca('  Joao da Silva  ');
    expect(r).toEqual({ comprimento: 13, tem_prefixo: false, prefixo: null });
    expect(JSON.stringify(r)).not.toContain('Joao');
  });

  it('reconhece prefixo de escopo conhecido', () => {
    expect(resumirTermoBusca('@empresa ACME')).toMatchObject({ tem_prefixo: true, prefixo: '@empresa' });
    expect(resumirTermoBusca('@interação kickoff')).toMatchObject({ prefixo: '@interação' });
  });

  it('prefere data-testid e id para identificar o elemento clicado', () => {
    const pai = document.createElement('div');
    pai.id = 'cartao-empresa';
    const filho = document.createElement('span');
    pai.appendChild(filho);
    document.body.appendChild(pai);
    expect(seletorEstavel(filho)).toBe('#cartao-empresa');
    pai.removeAttribute('id');
    pai.setAttribute('data-testid', 'cartao');
    expect(seletorEstavel(filho)).toBe('[data-testid="cartao"]');
    const solto = document.createElement('button');
    expect(seletorEstavel(solto)).toBe('button');
    expect(seletorEstavel(null)).toBeNull();
  });

  it('grava o sinal em error_logs com marcador de UX e resolvido=false', async () => {
    await registrarSinalUx('rage_click', { seletor: '#x', concluiu: false }, 'user-1');
    expect(fromMock).toHaveBeenCalledWith('error_logs');
    const linha: LinhaUx = insertMock.mock.calls[0]![0]![0]!;
    expect(linha.message).toBe('[UX] rage_click');
    expect(linha.user_id).toBe('user-1');
    expect(linha.severity).toBe('info');
    expect(linha.context).toMatchObject({ sinal: 'rage_click', concluiu: false, resolvido: false });
    expect(UX_SIGNAL_LEVEL).toBe('ux_signal');
  });

  it('nao grava em preview local', async () => {
    previewMock.mockReturnValue(true);
    await registrarSinalUx('busca_sem_resultado', { comprimento: 4 });
    expect(insertMock).not.toHaveBeenCalled();
  });

  it('engole falha da telemetria', async () => {
    insertMock.mockImplementationOnce(() => { throw new Error('boom'); });
    await expect(registrarSinalUx('rage_click', {})).resolves.toBeUndefined();
  });
});
