import type { CompanyFormData } from '@/components/forms/company/CompanyFormSchema';
import { PAPEIS_EMPRESA, type PapelEmpresa } from '@/hooks/useEmpresaPapeis';

/** O que outro sistema já sabe da empresa que alguém precisa cadastrar. */
export type EmpresaPedida = { nome: string; cnpj: string; papel: PapelEmpresa | null };

/**
 * `/empresas?novo=1&papel=fornecedor&nome=...&cnpj=...`: outro sistema manda para cá quem precisa
 * cadastrar uma empresa, já com o que sabe. O que não reconhece é ignorado; nada é gravado sem a pessoa salvar.
 */
export function empresaPelaUrl(params: URLSearchParams): EmpresaPedida | null {
  const nome = params.get('nome')?.trim().slice(0, 200) ?? '';
  // Letras e números: o CNPJ pode ter letras. CPF não entra.
  const cnpj = (params.get('cnpj') ?? '').toUpperCase().replace(/[^0-9A-Z]/g, '');
  const papel = PAPEIS_EMPRESA.find((p) => p === params.get('papel')?.trim().toLowerCase()) ?? null;
  const pedida: EmpresaPedida = { nome, cnpj: cnpj.length === 14 ? cnpj : '', papel };
  return pedida.nome || pedida.cnpj || pedida.papel ? pedida : null;
}

/** Os mesmos dados nos campos do formulário completo. Prestador e parceiro são marcados na ficha, depois de criar. */
export function noFormulario({ nome, cnpj, papel }: EmpresaPedida): Partial<CompanyFormData> {
  return {
    ...(nome && { nome_crm: nome }),
    ...(cnpj && { cnpj }),
    ...(papel === 'cliente' && { is_customer: true }),
    ...(papel === 'fornecedor' && { is_supplier: true }),
    ...(papel === 'transportadora' && { is_carrier: true }),
  };
}
