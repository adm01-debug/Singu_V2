import type { CompanyAddress } from '@/hooks/useCompanyRelatedData';

export interface ArgsEnderecoPrincipal {
  p_company_id: string;
  p_address_id: string;
  p_is_primary: true;
  p_tipo?: string;
  p_cep?: string;
  p_logradouro?: string;
  p_numero?: string;
  p_complemento?: string;
  p_bairro?: string;
  p_cidade?: string;
  p_estado?: string;
  p_pais?: string;
}

const ou = (v: string | null | undefined) => (v === null || v === undefined || v === '' ? undefined : v);

/** Já é o principal, ou não foi gravado ainda (sem id): não há o que trocar. */
export function podeTornarPrincipal(a: Pick<CompanyAddress, 'id' | 'is_primary'>): boolean {
  return !!a.id && a.is_primary !== true;
}

/**
 * Monta os argumentos de upsert_company_address_por_id preservando todos os campos do endereço
 * (a função grava todas as colunas que recebe) e marcando-o como principal. O banco desmarca os demais.
 */
export function montarArgsEnderecoPrincipal(companyId: string, a: CompanyAddress): ArgsEnderecoPrincipal {
  if (!companyId) throw new Error('Empresa não identificada.');
  if (!a.id) throw new Error('Salve o endereço antes de torná-lo principal.');
  return {
    p_company_id: companyId,
    p_address_id: a.id,
    p_is_primary: true,
    p_tipo: ou(a.tipo),
    p_cep: ou(a.cep),
    p_logradouro: ou(a.logradouro),
    p_numero: ou(a.numero),
    p_complemento: ou(a.complemento),
    p_bairro: ou(a.bairro),
    p_cidade: ou(a.cidade),
    p_estado: ou(a.estado),
    p_pais: ou(a.pais),
  };
}
