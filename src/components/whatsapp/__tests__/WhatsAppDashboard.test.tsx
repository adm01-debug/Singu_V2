import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen } from '@testing-library/react';
import { format } from 'date-fns';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { WhatsAppDashboard } from '../WhatsAppDashboard';
import { calcularKpisWhatsApp } from '@/lib/whatsappKpis';

const mocks = vi.hoisted(() => ({ from: vi.fn(), range: vi.fn(), eq: vi.fn(), order: vi.fn() }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));

interface Linha { id: string; from_me: boolean; timestamp: string; content: string; message_type: string }

const linha = (i: number, fromMe: boolean, timestamp: string): Linha => ({
  id: `m-${i}`, from_me: fromMe, timestamp, content: `texto ${i}`, message_type: 'text',
});

function consulta(linhas: Linha[], error: Error | null = null) {
  let resposta = { data: linhas, count: linhas.length, error };
  const query = {
    select: vi.fn(), eq: vi.fn(), order: vi.fn(), limit: vi.fn(),
    range: vi.fn((de: number, ate: number) => {
      mocks.range(de, ate);
      resposta = { data: linhas.slice(de, ate + 1), count: linhas.length, error };
      return query;
    }),
    then: (ok: (v: typeof resposta) => unknown, falha?: (e: unknown) => unknown) =>
      Promise.resolve(resposta).then(ok, falha),
  };
  for (const metodo of [query.select, query.limit]) metodo.mockReturnValue(query);
  query.eq.mockImplementation((coluna: string, valor: string) => { mocks.eq(coluna, valor); return query; });
  query.order.mockImplementation((coluna: string) => { mocks.order(coluna); return query; });
  return query;
}

function montar(mensagens: Linha[], error: Error | null = null) {
  mocks.from.mockImplementation((tabela: string) => {
    if (tabela !== 'whatsapp_messages') {
      const vazia = consulta([]);
      vazia.eq.mockReturnValue(vazia);
      vazia.order.mockReturnValue(vazia);
      return vazia;
    }
    return consulta(mensagens, error);
  });
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <WhatsAppDashboard contactId="contato-1" />
    </QueryClientProvider>,
  );
}

const valorDe = (rotulo: string) => screen.getByText(rotulo).nextElementSibling?.textContent;

beforeEach(() => vi.clearAllMocks());

describe('calcularKpisWhatsApp', () => {
  it('conta por direção e mede da primeira mensagem sem resposta até o envio', () => {
    expect(calcularKpisWhatsApp([
      { from_me: true, timestamp: '2026-01-01T09:00:00Z' },
      { from_me: false, timestamp: '2026-01-01T10:00:00Z' },
      { from_me: false, timestamp: '2026-01-01T10:05:00Z' },
      { from_me: true, timestamp: '2026-01-01T10:10:00Z' },
      { from_me: true, timestamp: '2026-01-01T10:11:00Z' },
      { from_me: false, timestamp: '2026-01-01T11:00:00Z' },
      { from_me: true, timestamp: '2026-01-01T11:20:00Z' },
    ])).toEqual({ enviadas: 4, recebidas: 3, tempoRespostaSegundos: 900 });
  });

  it('usa a mediana, sem deixar uma retomada de dias distorcer o tempo', () => {
    expect(calcularKpisWhatsApp([
      { from_me: false, timestamp: '2026-01-01T10:00:00Z' },
      { from_me: true, timestamp: '2026-01-01T10:01:00Z' },
      { from_me: false, timestamp: '2026-01-01T11:00:00Z' },
      { from_me: true, timestamp: '2026-01-01T11:02:00Z' },
      { from_me: false, timestamp: '2026-01-01T12:00:00Z' },
      { from_me: true, timestamp: '2026-01-09T12:00:00Z' },
    ])?.tempoRespostaSegundos).toBe(120);
  });

  it('não inventa indicadores sem dados', () => {
    expect(calcularKpisWhatsApp([])).toBeNull();
    expect(calcularKpisWhatsApp([{ from_me: false, timestamp: '2026-01-01T10:00:00Z' }]))
      .toEqual({ enviadas: 0, recebidas: 1, tempoRespostaSegundos: null });
  });
});

describe('WhatsAppDashboard', () => {
  it('calcula os indicadores direto das mensagens, além do limite de 1000 linhas', async () => {
    const mensagens = Array.from({ length: 1500 }, (_, i) =>
      linha(i, i % 3 === 2, new Date(Date.UTC(2026, 0, 1, 0, i)).toISOString()));
    montar(mensagens);

    expect(await screen.findByText('KPIs WhatsApp')).toBeInTheDocument();
    expect(valorDe('Enviadas')).toBe('500');
    expect(valorDe('Recebidas')).toBe('1000');
    expect(screen.getByText('2 minutos')).toBeInTheDocument();
    expect(mocks.range.mock.calls).toEqual([[0, 999], [1000, 1999]]);
    expect(mocks.from).not.toHaveBeenCalledWith('whatsapp_kpis');
    expect(mocks.from).not.toHaveBeenCalledWith('whatsapp_messages_index');
    // Histórico (2 páginas) e mensagens recentes: sempre do usuário e do contato, pelo horário da mensagem.
    expect(mocks.eq.mock.calls.filter(([c, v]) => c === 'user_id' && v === 'usuario-1')).toHaveLength(3);
    expect(mocks.eq.mock.calls.filter(([c, v]) => c === 'contact_id' && v === 'contato-1')).toHaveLength(3);
    expect(mocks.order.mock.calls.map(([c]) => c)).not.toContain('created_at');
    expect(mocks.order).toHaveBeenCalledWith('timestamp');
  });

  it('mostra esperas longas em dias, não em milhares de minutos', async () => {
    montar([
      linha(0, false, '2026-01-01T10:00:00Z'),
      linha(1, true, '2026-01-10T10:00:00Z'),
    ]);

    expect(await screen.findByText('9 dias')).toBeInTheDocument();
    expect(screen.getByText(format(new Date('2026-01-10T10:00:00Z'), 'dd/MM/yy HH:mm'))).toBeInTheDocument();
  });

  it('avisa quando a leitura das mensagens falha', async () => {
    montar([], new Error('falha'));
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível carregar o WhatsApp');
  });
});
