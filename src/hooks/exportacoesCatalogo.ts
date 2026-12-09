import { supabase } from '@/integrations/supabase/client';
import {
  validarEmpresaEscolhida, validarInicio, validarPeriodoExportacao, validarQuantidade, validarSituacaoEmpresa, validarUf, LIMITE_PADRAO,
} from '@/hooks/exportacoes.regras';

export type CampoKind = 'quantidade' | 'inicio' | 'status' | 'de' | 'ate' | 'vendedor' | 'minhaCarteira' | 'empresa' | 'empresas'
  | 'empresaOpcional' | 'situacaoEmpresa' | 'uf' | 'soClientes';
export type GrupoExportacao = 'Empresas' | 'Contatos' | 'Negócios e interações' | 'Uma empresa' | 'Backup';

export interface Campo { chave: CampoKind; rotulo: string; ajuda?: string }
export interface Valores { campos: Record<string, string>; empresas: string[]; userId: string }
export interface Exportacao {
  id: string;
  grupo: GrupoExportacao;
  titulo: string;
  descricao: string;
  formato: 'csv' | 'json';
  campos: Campo[];
  executar: (v: Valores) => PromiseLike<{ data: unknown; error: unknown }>;
}

export const MAXIMO_EMPRESAS_LOTE = 200;
const qtd = (v: Valores) => Number(v.campos.quantidade || LIMITE_PADRAO);
const inicio = (v: Valores) => Number(v.campos.inicio || 0);
const texto = (v: Valores, k: string) => (v.campos[k] ?? '').trim() || undefined;
const dono = (v: Valores) => (v.campos.minhaCarteira === 'sim' ? v.userId : undefined);

const Q: Campo = { chave: 'quantidade', rotulo: 'Quantidade máxima de linhas' };
const I: Campo = { chave: 'inicio', rotulo: 'Começar a partir da linha', ajuda: 'Use para exportar em partes: 0, depois o tamanho do lote, e assim por diante.' };
const S: Campo = { chave: 'status', rotulo: 'Situação (opcional)', ajuda: 'Texto igual ao cadastrado, por exemplo "ativo". Em branco = todas.' };
const MINHA: Campo = { chave: 'minhaCarteira', rotulo: 'Somente a minha carteira' };

export const EXPORTACOES: Exportacao[] = [
  { id: 'empresas_basico', grupo: 'Empresas', titulo: 'Empresas — lista básica', formato: 'csv', campos: [Q],
    descricao: 'CNPJ, razão social, situação, e-mail e telefone principais.',
    executar: (v) => supabase.rpc('export_companies_csv', { p_limit: qtd(v) }) },
  { id: 'empresas_completo', grupo: 'Empresas', titulo: 'Empresas — visão completa', formato: 'csv', campos: [MINHA, Q, I],
    descricao: 'Ramo, responsável, score, última interação, total de interações e data de criação.',
    executar: (v) => supabase.rpc('export_companies_full', { filter_user_id: dono(v), max_limit: qtd(v), start_offset: inicio(v) }) },
  { id: 'empresas_situacao', grupo: 'Empresas', titulo: 'Empresas — por situação, com score', formato: 'csv', campos: [S, Q, I],
    descricao: 'Contato principal, cidade, estado, score e total de interações por empresa.',
    executar: (v) => supabase.rpc('export_companies_csv_format', { filter_status: texto(v, 'status'), max_limit: qtd(v), start_offset: inicio(v) }) },
  { id: 'empresas_vendedor', grupo: 'Empresas', titulo: 'Empresas — por vendedor, com compras', formato: 'csv', campos: [{ chave: 'vendedor', rotulo: 'Vendedor (opcional)' }, S, Q],
    descricao: 'Vendedor responsável, valor total de compras e se o cliente está ativado.',
    executar: (v) => supabase.rpc('export_companies_csv_v2', {
      p_vendedor_id: v.campos.vendedor ? Number(v.campos.vendedor) : undefined, p_status: texto(v, 'status'), p_limit: qtd(v),
    }) },
  { id: 'empresas_bi', grupo: 'Empresas', titulo: 'Empresas — base para BI', formato: 'csv', campos: [Q],
    descricao: 'Contatos, interações, ticket médio e valor de compras para análise em planilha ou BI.',
    executar: (v) => supabase.rpc('export_bi_companies', { p_limit: qtd(v) }) },
  { id: 'empresas_filtros', grupo: 'Empresas', titulo: 'Empresas — por situação, UF e clientes', formato: 'csv',
    campos: [{ chave: 'situacaoEmpresa', rotulo: 'Situação (opcional)' }, { chave: 'uf', rotulo: 'UF do endereço principal (opcional)' }, { chave: 'soClientes', rotulo: 'Somente clientes' }],
    descricao: 'CNPJ, nomes, e-mail, telefone, UF, cidade, situação e data da última interação, sem limite de linhas.',
    executar: (v) => {
      const situacao = texto(v, 'situacaoEmpresa');
      const uf = texto(v, 'uf')?.toUpperCase();
      return supabase.rpc('export_companies_csv_filtros', {
        p_filters: { ...(situacao ? { status: situacao } : {}), ...(uf ? { uf } : {}), ...(v.campos.soClientes === 'sim' ? { is_customer: 'true' } : {}) },
      });
    } },
  { id: 'contatos_geral', grupo: 'Contatos', titulo: 'Contatos — lista com empresa', formato: 'csv', campos: [Q],
    descricao: 'Nome, cargo, e-mail e telefone principais e empresa.',
    executar: (v) => supabase.rpc('export_contacts_csv', { p_limit: qtd(v) }) },
  { id: 'contatos_resumido', grupo: 'Contatos', titulo: 'Contatos — lista resumida', formato: 'csv', campos: [Q],
    descricao: 'Nome, empresa, e-mail, telefone e cargo, em ordem alfabética.',
    executar: (v) => supabase.rpc('export_contacts_to_csv', { p_limit: qtd(v) }) },
  { id: 'contatos_empresa', grupo: 'Contatos', titulo: 'Contatos de uma empresa', formato: 'csv', campos: [{ chave: 'empresa', rotulo: 'Empresa' }],
    descricao: 'Todos os contatos da empresa escolhida, com WhatsApp.',
    executar: (v) => supabase.rpc('export_contacts_csv', { p_company_id: v.empresas[0] }) },
  { id: 'contatos_por_empresa', grupo: 'Contatos', titulo: 'Contatos por empresa (uma ou todas)', formato: 'csv', campos: [{ chave: 'empresaOpcional', rotulo: 'Empresa (em branco = todas)' }],
    descricao: 'Nome, cargo, e-mail, telefone, WhatsApp, empresa e data de cadastro de cada contato.',
    executar: (v) => supabase.rpc('export_contacts_csv_por_empresa', { p_company_id: v.empresas[0] }) },
  { id: 'negocios', grupo: 'Negócios e interações', titulo: 'Negócios', formato: 'csv', campos: [MINHA, S, Q],
    descricao: 'Título, empresa, valor, etapa, probabilidade, previsão de fechamento e responsável.',
    executar: (v) => supabase.rpc('export_deals_full', {
      p_filters: { ...(texto(v, 'status') ? { status: texto(v, 'status') } : {}), ...(dono(v) ? { user_id: dono(v) } : {}) }, p_limit: qtd(v),
    }) },
  { id: 'interacoes_bi', grupo: 'Negócios e interações', titulo: 'Interações — base para BI', formato: 'csv', campos: [{ chave: 'de', rotulo: 'De' }, { chave: 'ate', rotulo: 'Até' }, Q],
    descricao: 'Tipo, canal, vendedor, data e se há retorno pendente.',
    executar: (v) => supabase.rpc('export_bi_interactions', { p_start_date: texto(v, 'de'), p_end_date: texto(v, 'ate'), p_limit: qtd(v) }) },
  { id: 'empresa_completa', grupo: 'Uma empresa', titulo: 'Empresa — dossiê completo', formato: 'json', campos: [{ chave: 'empresa', rotulo: 'Empresa' }],
    descricao: 'Cadastro, contatos, endereços e totais de interações da empresa.',
    executar: (v) => supabase.rpc('export_company_full', { p_company_id: v.empresas[0] }) },
  { id: 'empresa_json', grupo: 'Uma empresa', titulo: 'Empresa — com dados de cliente', formato: 'json', campos: [{ chave: 'empresa', rotulo: 'Empresa' }],
    descricao: 'Cadastro, contatos, dados de cliente e interações.',
    executar: (v) => supabase.rpc('export_company_json', { p_company_id: v.empresas[0] }) },
  { id: 'empresas_lote', grupo: 'Uma empresa', titulo: 'Empresas escolhidas — resumo em lote', formato: 'json', campos: [{ chave: 'empresas', rotulo: `Empresas (até ${MAXIMO_EMPRESAS_LOTE})` }],
    descricao: 'Cadastro, contato, localização, contatos e compras de cada empresa escolhida.',
    executar: (v) => supabase.rpc('export_companies_batch', { p_company_ids: v.empresas }) },
  { id: 'backup', grupo: 'Backup', titulo: 'Backup da carteira', formato: 'json', campos: [MINHA],
    descricao: 'Empresas, contatos e demais dados da carteira em um único arquivo.',
    executar: (v) => supabase.rpc('export_full_backup', { p_user_id: dono(v) }) },
];

/** Valida o formulário de uma exportação; devolve a primeira mensagem de erro ou `null`. */
export function validarExportacao(e: Exportacao, v: Valores): string | null {
  for (const c of e.campos) {
    if (c.chave === 'quantidade') { const m = validarQuantidade(v.campos.quantidade ?? String(LIMITE_PADRAO)); if (m) return m; }
    if (c.chave === 'inicio') { const m = validarInicio(v.campos.inicio ?? ''); if (m) return m; }
    if (c.chave === 'empresa') { const m = validarEmpresaEscolhida(v.empresas[0] ?? ''); if (m) return m; }
    if (c.chave === 'empresas') {
      if (v.empresas.length === 0) return 'Escolha ao menos uma empresa.';
      if (v.empresas.length > MAXIMO_EMPRESAS_LOTE) return `Escolha no máximo ${MAXIMO_EMPRESAS_LOTE} empresas.`;
    }
  }
  const situacao = validarSituacaoEmpresa(v.campos.situacaoEmpresa ?? '');
  if (situacao) return situacao;
  const uf = validarUf(v.campos.uf ?? '');
  if (uf) return uf;
  if (e.campos.some((c) => c.chave === 'de')) {
    const m = validarPeriodoExportacao(v.campos.de ?? '', v.campos.ate ?? '');
    if (m) return m;
  }
  return null;
}
