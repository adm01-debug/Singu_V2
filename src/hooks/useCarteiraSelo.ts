import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import { callCarteiraRpc } from '@/lib/carteiraRpc';
import { CarteiraSeloSchema, type CarteiraSelo } from '@/types/carteira';

/**
 * Selo da carteira de uma empresa (ficha, cards das listas, contatos da empresa).
 *
 * Uma lista com 50 cards chamaria a RPC 50 vezes; aqui os pedidos do mesmo "tick" são juntados num
 * lote só (`carteira_selos(company_ids[])`, até 200 por chamada) e cada card recebe a sua linha.
 * Empresa fora da carteira de quem vê (ou sem registro de cliente) volta `null`: nada é exibido.
 */
const LOTE_MAX = 200;

type Pendente = { resolve: (valor: CarteiraSelo | null) => void; reject: (erro: unknown) => void };
let fila = new Map<string, Pendente[]>();
let agendado = false;

async function despachar(): Promise<void> {
  const atual = fila;
  fila = new Map();
  agendado = false;
  const ids = [...atual.keys()];
  for (let i = 0; i < ids.length; i += LOTE_MAX) {
    const lote = ids.slice(i, i + LOTE_MAX);
    try {
      const data = await callCarteiraRpc('carteira_selos', { p_company_ids: lote });
      const linhas = z.array(CarteiraSeloSchema).parse(data ?? []);
      const porEmpresa = new Map(linhas.map((linha) => [linha.company_id, linha]));
      for (const id of lote) atual.get(id)?.forEach((p) => p.resolve(porEmpresa.get(id) ?? null));
    } catch (erro) {
      for (const id of lote) atual.get(id)?.forEach((p) => p.reject(erro));
    }
  }
}

export function carregarSeloEmLote(companyId: string): Promise<CarteiraSelo | null> {
  return new Promise((resolve, reject) => {
    const lista = fila.get(companyId) ?? [];
    lista.push({ resolve, reject });
    fila.set(companyId, lista);
    if (!agendado) {
      agendado = true;
      setTimeout(() => { void despachar(); }, 15);
    }
  });
}

/** Prefixo para invalidar todos os selos (depois de proteger/retirar proteção). */
export const CARTEIRA_SELO_KEY = ['carteira-selo'] as const;

export function useCarteiraSelo(companyId: string | null | undefined) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CARTEIRA_SELO_KEY, user?.id, companyId],
    queryFn: () => carregarSeloEmLote(companyId as string),
    enabled: !!user && !!companyId,
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
    retry: 1,
  });
}
