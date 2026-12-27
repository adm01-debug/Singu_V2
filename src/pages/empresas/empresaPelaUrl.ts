import type { CompanyFormData } from '@/components/forms/company/CompanyFormSchema';

export type EmpresaPreenchida = Partial<Pick<CompanyFormData, 'nome_crm' | 'cnpj' | 'is_customer' | 'is_supplier' | 'is_carrier'>>;

const PAPEL: Record<string, EmpresaPreenchida> = {
  cliente: { is_customer: true },
  fornecedor: { is_supplier: true },
  transportadora: { is_carrier: true },
};

/**
 * `/empresas?novo=1&papel=fornecedor&nome=...&cnpj=...`: outro sistema manda para cá quem precisa
 * cadastrar uma empresa, já com o que sabe. O que não reconhece é ignorado; nada é gravado sem a pessoa salvar.
 */
export function empresaPelaUrl(params: URLSearchParams): EmpresaPreenchida | null {
  const nome = params.get('nome')?.trim().slice(0, 200);
  // Letras e números: o CNPJ pode ter letras. CPF não entra.
  const cnpj = (params.get('cnpj') ?? '').toUpperCase().replace(/[^0-9A-Z]/g, '');
  const papel = params.get('papel')?.trim().toLowerCase() ?? '';
  const preenchida: EmpresaPreenchida = {
    ...(Object.hasOwn(PAPEL, papel) ? PAPEL[papel] : {}),
    ...(nome ? { nome_crm: nome } : {}),
    ...(cnpj.length === 14 ? { cnpj } : {}),
  };
  return Object.keys(preenchida).length > 0 ? preenchida : null;
}
