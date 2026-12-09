/**
 * Regras puras da fatia "Carteira em lote e estrutura". Cada função espelha o que a RPC do banco
 * valida (ou o que ela NÃO valida e, por isso, precisa de regra no front). Sem I/O: testável.
 */
import { z } from 'zod';

/** Erro de regra de negócio (mensagem já em português, segura para mostrar ao usuário). */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

/** O banco não limita o tamanho do lote; o front limita para evitar UPDATE gigante numa transação só. */
export const LIMITE_LOTE = 200;
export const LIMITE_DESTINOS_REDISTRIBUICAO = 20;
export const LIMITE_OBSERVACAO = 500;
export const DIAS_MAX_FOLLOWUP = 365;

export const STATUS_EMPRESA = ['ativo', 'inativo', 'suspenso'] as const;
export type StatusEmpresa = (typeof STATUS_EMPRESA)[number];
export const ROTULO_STATUS: Record<StatusEmpresa, string> = {
  ativo: 'Ativo',
  inativo: 'Inativo',
  suspenso: 'Suspenso',
};

export const TIPOS_COOPERATIVA = ['CENTRAL', 'SINGULAR', 'PAC'] as const;
export type TipoCooperativa = (typeof TIPOS_COOPERATIVA)[number];

/** `main` é reservado: quem cria o grupo já entra como principal (create_economic_group). */
export const PAPEIS_GRUPO = ['member', 'subsidiary', 'branch'] as const;
export type PapelGrupo = (typeof PAPEIS_GRUPO)[number];
export const ROTULO_PAPEL_GRUPO: Record<PapelGrupo, string> = {
  member: 'Membro',
  subsidiary: 'Subsidiária',
  branch: 'Filial',
};

export const FRASE_REDISTRIBUIR = 'REDISTRIBUIR';
export const FRASE_MESCLAR = 'MESCLAR';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function ehUuid(valor: string | null | undefined): valor is string {
  return typeof valor === 'string' && UUID.test(valor);
}

/** Remove vazios/inválidos e duplicados, preservando a ordem. */
export function normalizarIds(ids: readonly string[]): string[] {
  const vistos = new Set<string>();
  for (const id of ids) {
    const limpo = id.trim();
    if (ehUuid(limpo)) vistos.add(limpo);
  }
  return [...vistos];
}

/** Seleção explícita obrigatória: 1 a LIMITE_LOTE empresas distintas. */
export function validarSelecaoLote(ids: readonly string[]): string[] {
  const unicos = normalizarIds(ids);
  if (unicos.length === 0) throw new ErroDeRegra('Selecione ao menos uma empresa.');
  if (unicos.length > LIMITE_LOTE) {
    throw new ErroDeRegra(`Limite de ${LIMITE_LOTE} empresas por lote (selecionadas: ${unicos.length}).`);
  }
  return unicos;
}

export function validarStatusLote(status: string): StatusEmpresa {
  if ((STATUS_EMPRESA as readonly string[]).includes(status)) return status as StatusEmpresa;
  throw new ErroDeRegra('Status inválido. Use ativo, inativo ou suspenso.');
}

export interface VendedorLite {
  id: number;
  name: string;
  is_active: boolean | null;
  is_vendedor: boolean | null;
  is_sdr: boolean | null;
  afastado_ate: string | null;
}

/** Hoje no calendário local, 'YYYY-MM-DD' (toISOString deslocaria o dia por causa do UTC). */
export function dataLocalHoje(agora: Date = new Date()): string {
  const m = String(agora.getMonth() + 1).padStart(2, '0');
  const d = String(agora.getDate()).padStart(2, '0');
  return `${agora.getFullYear()}-${m}-${d}`;
}

function criarDataLocal(iso: string): Date | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(iso)) return null;
  const [ano, mes, dia] = iso.split('-').map(Number);
  const data = new Date(ano, mes - 1, dia, 12, 0, 0);
  const ok = data.getFullYear() === ano && data.getMonth() === mes - 1 && data.getDate() === dia;
  return ok ? data : null;
}

export function somarDias(iso: string, dias: number): string {
  const base = criarDataLocal(iso);
  if (!base) throw new ErroDeRegra('Data inválida.');
  base.setDate(base.getDate() + dias);
  return dataLocalHoje(base);
}

/** Vendedor de destino: precisa existir, estar ativo, ser vendedor e não estar afastado hoje. */
export function validarVendedorDestino(vendedor: VendedorLite | null | undefined, hoje: string = dataLocalHoje()): VendedorLite {
  if (!vendedor) throw new ErroDeRegra('Escolha o vendedor de destino.');
  if (!vendedor.is_active) throw new ErroDeRegra(`${vendedor.name} está inativo e não pode receber clientes.`);
  if (!vendedor.is_vendedor) throw new ErroDeRegra(`${vendedor.name} não está cadastrado como vendedor.`);
  if (vendedor.afastado_ate && vendedor.afastado_ate >= hoje) {
    throw new ErroDeRegra(`${vendedor.name} está afastado até ${formatarDataBr(vendedor.afastado_ate)}.`);
  }
  return vendedor;
}

export function formatarDataBr(iso: string): string {
  const [a, m, d] = iso.slice(0, 10).split('-');
  return `${d}/${m}/${a}`;
}

/** Follow-up em lote: data real, de hoje até 365 dias à frente (o banco aceita qualquer data). */
export function validarDataFollowup(data: string, hoje: string = dataLocalHoje()): string {
  if (!criarDataLocal(data)) throw new ErroDeRegra('Informe uma data de follow-up válida.');
  if (data < hoje) throw new ErroDeRegra('A data do follow-up não pode estar no passado.');
  if (data > somarDias(hoje, DIAS_MAX_FOLLOWUP)) {
    throw new ErroDeRegra(`O follow-up deve ser agendado em até ${DIAS_MAX_FOLLOWUP} dias.`);
  }
  return data;
}

/** Observação opcional (vazia vira null, e o banco usa o texto padrão). */
export function validarObservacao(texto: string): string | null {
  const limpo = texto.trim();
  if (limpo.length > LIMITE_OBSERVACAO) {
    throw new ErroDeRegra(`A observação deve ter no máximo ${LIMITE_OBSERVACAO} caracteres.`);
  }
  return limpo === '' ? null : limpo;
}

/** Confirmação digitada: ignora caixa e espaços nas pontas. */
export function confirmacaoDigitadaOk(digitado: string, frase: string): boolean {
  return digitado.trim().toUpperCase() === frase.toUpperCase();
}

export interface EntradaRedistribuicao {
  usuarioLogadoId: string | null | undefined;
  deUserId: string;
  destinos: readonly string[];
  totalEmpresas: number;
}

/**
 * redistribute_portfolio move TODAS as empresas do `deUserId` em rodízio. O banco só confere que
 * `deUserId` é o próprio usuário; não impede destino igual à origem, repetido ou inexistente.
 */
export function validarRedistribuicao(e: EntradaRedistribuicao): string[] {
  if (!e.usuarioLogadoId || e.deUserId !== e.usuarioLogadoId) {
    throw new ErroDeRegra('Só é possível redistribuir a sua própria carteira.');
  }
  if (e.totalEmpresas <= 0) throw new ErroDeRegra('Você não tem empresas para redistribuir.');
  const destinos = normalizarIds(e.destinos);
  if (destinos.length === 0) throw new ErroDeRegra('Escolha ao menos um usuário de destino.');
  if (destinos.length > LIMITE_DESTINOS_REDISTRIBUICAO) {
    throw new ErroDeRegra(`Escolha no máximo ${LIMITE_DESTINOS_REDISTRIBUICAO} destinos.`);
  }
  if (destinos.includes(e.deUserId)) {
    throw new ErroDeRegra('O destino não pode incluir você mesmo: a carteira não mudaria de dono.');
  }
  return destinos;
}

/** Quantas empresas cada destino recebe (rodízio na ordem de criação: os primeiros ficam com o resto). */
export function distribuicaoPrevista(total: number, destinos: number): number[] {
  if (destinos <= 0 || total <= 0) return [];
  const base = Math.floor(total / destinos);
  const resto = total % destinos;
  return Array.from({ length: destinos }, (_, i) => base + (i < resto ? 1 : 0));
}

export interface EmpresaMescla {
  id: string;
  cnpj: string | null;
}

function soDigitos(valor: string | null | undefined): string {
  return (valor ?? '').replace(/\D/g, '');
}

/** CNPJs que existem nas duas empresas e são diferentes: provável mescla errada. */
export function cnpjsDivergem(a: string | null | undefined, b: string | null | undefined): boolean {
  const da = soDigitos(a);
  const db = soDigitos(b);
  return da !== '' && db !== '' && da !== db;
}

export interface EntradaMescla {
  manter: EmpresaMescla | null;
  mesclar: EmpresaMescla | null;
  cnpjDivergenteConfirmado: boolean;
}

/** merge_duplicate_companies: as duas precisam ser suas (o banco confere), distintas e, se o CNPJ diverge, confirmadas. */
export function validarMescla(e: EntradaMescla): { keepId: string; mergeId: string } {
  if (!e.manter || !e.mesclar) throw new ErroDeRegra('Escolha a empresa a manter e a duplicada a mesclar.');
  if (e.manter.id === e.mesclar.id) throw new ErroDeRegra('A empresa a manter e a duplicada devem ser diferentes.');
  if (cnpjsDivergem(e.manter.cnpj, e.mesclar.cnpj) && !e.cnpjDivergenteConfirmado) {
    throw new ErroDeRegra('Os CNPJs são diferentes: confirme que são a mesma empresa para mesclar.');
  }
  return { keepId: e.manter.id, mergeId: e.mesclar.id };
}

export interface EntradaGrupo {
  nome: string;
  descricao: string;
  empresaPrincipalId: string | null;
}

/** create_economic_group só exige `name` NOT NULL; texto vazio passaria. */
export function validarNovoGrupo(e: EntradaGrupo): { nome: string; descricao: string | null; empresaPrincipalId: string } {
  const nome = e.nome.trim().replace(/\s+/g, ' ');
  if (nome.length < 3) throw new ErroDeRegra('O nome do grupo deve ter ao menos 3 caracteres.');
  if (nome.length > 120) throw new ErroDeRegra('O nome do grupo deve ter no máximo 120 caracteres.');
  const descricao = e.descricao.trim();
  if (descricao.length > LIMITE_OBSERVACAO) {
    throw new ErroDeRegra(`A descrição deve ter no máximo ${LIMITE_OBSERVACAO} caracteres.`);
  }
  if (!ehUuid(e.empresaPrincipalId)) throw new ErroDeRegra('Escolha a empresa principal do grupo.');
  return { nome, descricao: descricao === '' ? null : descricao, empresaPrincipalId: e.empresaPrincipalId };
}

export interface EntradaMembroGrupo {
  grupoId: string | null;
  empresaId: string | null;
  papel: string;
  empresaPrincipalDoGrupoId: string | null;
}

/**
 * add_to_economic_group faz upsert do papel: incluir a empresa principal com outro papel
 * rebaixaria o papel `main` dela, então a regra bloqueia.
 */
export function validarMembroGrupo(e: EntradaMembroGrupo): { grupoId: string; empresaId: string; papel: PapelGrupo } {
  if (!ehUuid(e.grupoId)) throw new ErroDeRegra('Escolha o grupo econômico.');
  if (!ehUuid(e.empresaId)) throw new ErroDeRegra('Escolha a empresa que entrará no grupo.');
  if (!(PAPEIS_GRUPO as readonly string[]).includes(e.papel)) throw new ErroDeRegra('Papel inválido para o grupo.');
  if (e.empresaPrincipalDoGrupoId && e.empresaPrincipalDoGrupoId === e.empresaId) {
    throw new ErroDeRegra('Esta empresa já é a principal do grupo e não pode mudar de papel.');
  }
  return { grupoId: e.grupoId, empresaId: e.empresaId, papel: e.papel as PapelGrupo };
}

export interface EntradaHierarquia {
  empresaId: string | null;
  tipo: string;
  centralId: string | null;
  singularId: string | null;
}

/**
 * definir_hierarquia_cooperativa só confere o tipo. A coerência dos vínculos é regra do front:
 * CENTRAL não tem pai; SINGULAR exige a central; PAC exige a singular (central é opcional).
 */
export function validarHierarquia(e: EntradaHierarquia): {
  empresaId: string;
  tipo: TipoCooperativa;
  centralId: string | null;
  singularId: string | null;
} {
  if (!ehUuid(e.empresaId)) throw new ErroDeRegra('Escolha a empresa.');
  if (!(TIPOS_COOPERATIVA as readonly string[]).includes(e.tipo)) {
    throw new ErroDeRegra('Tipo deve ser CENTRAL, SINGULAR ou PAC.');
  }
  const tipo = e.tipo as TipoCooperativa;
  const central = tipo === 'CENTRAL' ? null : (e.centralId || null);
  const singular = tipo === 'PAC' ? (e.singularId || null) : null;
  if (tipo === 'SINGULAR' && !central) throw new ErroDeRegra('Uma singular precisa da central a que pertence.');
  if (tipo === 'PAC' && !singular) throw new ErroDeRegra('Um PAC precisa da singular a que pertence.');
  if (central && !ehUuid(central)) throw new ErroDeRegra('Central inválida.');
  if (singular && !ehUuid(singular)) throw new ErroDeRegra('Singular inválida.');
  if (central === e.empresaId || singular === e.empresaId) {
    throw new ErroDeRegra('A empresa não pode ser a própria central ou singular.');
  }
  if (central && singular && central === singular) {
    throw new ErroDeRegra('Central e singular devem ser empresas diferentes.');
  }
  return { empresaId: e.empresaId, tipo, centralId: central, singularId: singular };
}

export interface TerritorioLite {
  id: string;
  name: string;
  states: string[] | null;
  cities: string[] | null;
  manager_id: string | null;
  is_active: boolean | null;
}

export interface EnderecoLite {
  estado: string | null;
  cidade: string | null;
}

/** Mesmo critério de assign_company_to_territory: ativo e (UF ou cidade batendo, comparação exata). */
export function territoriosCompativeis(enderecos: readonly EnderecoLite[], territorios: readonly TerritorioLite[]): TerritorioLite[] {
  return territorios.filter(
    (t) =>
      t.is_active === true &&
      enderecos.some(
        (e) =>
          (e.estado != null && (t.states ?? []).includes(e.estado)) ||
          (e.cidade != null && (t.cities ?? []).includes(e.cidade)),
      ),
  );
}

export interface AvaliacaoTerritorio {
  podeAtribuir: boolean;
  territorio: TerritorioLite | null;
  motivo: string | null;
}

/**
 * assign_company_to_territory troca o dono (`user_id`) da empresa para o responsável do território,
 * escolhendo um território qualquer entre os compatíveis (LIMIT 1 sem ordem). Para não ficar à
 * mercê do acaso nem deixar a empresa sem dono, só libera quando o resultado é único e sem surpresa.
 */
export function avaliarAtribuicaoTerritorio(
  enderecos: readonly EnderecoLite[],
  territorios: readonly TerritorioLite[],
  usuarioLogadoId: string | null | undefined,
): AvaliacaoTerritorio {
  if (enderecos.every((e) => !e.estado && !e.cidade)) {
    return { podeAtribuir: false, territorio: null, motivo: 'A empresa não tem endereço com estado ou cidade.' };
  }
  const compativeis = territoriosCompativeis(enderecos, territorios);
  if (compativeis.length === 0) {
    return { podeAtribuir: false, territorio: null, motivo: 'Nenhum território ativo cobre o estado ou a cidade da empresa.' };
  }
  if (compativeis.some((t) => !t.manager_id)) {
    return {
      podeAtribuir: false,
      territorio: compativeis[0],
      motivo: 'Há território compatível sem responsável: a empresa ficaria sem dono.',
    };
  }
  const gerentes = new Set(compativeis.map((t) => t.manager_id));
  if (gerentes.size > 1) {
    return {
      podeAtribuir: false,
      territorio: null,
      motivo: `${compativeis.length} territórios cobrem a empresa com responsáveis diferentes; o banco escolheria um sem critério.`,
    };
  }
  const alvo = compativeis[0];
  if (alvo.manager_id === usuarioLogadoId) {
    return { podeAtribuir: false, territorio: alvo, motivo: 'A empresa já está com o responsável deste território (você).' };
  }
  return { podeAtribuir: true, territorio: alvo, motivo: null };
}

export function validarSdr(e: { customerId: string | null; sdrId: number | null; sdrNome: string | null }): {
  customerId: string;
  sdrId: number;
  sdrNome: string;
} {
  if (!ehUuid(e.customerId)) throw new ErroDeRegra('Cliente não encontrado para esta empresa.');
  if (e.sdrId == null || !Number.isInteger(e.sdrId) || e.sdrId <= 0) throw new ErroDeRegra('Escolha o SDR.');
  const nome = (e.sdrNome ?? '').trim();
  if (nome === '') throw new ErroDeRegra('O SDR escolhido não tem nome cadastrado.');
  return { customerId: e.customerId, sdrId: e.sdrId, sdrNome: nome };
}

export function validarEmpresaCliente(empresaId: string | null, vendedorId: number | null): { empresaId: string; vendedorId: number | null } {
  if (!ehUuid(empresaId)) throw new ErroDeRegra('Escolha a empresa.');
  if (vendedorId != null && (!Number.isInteger(vendedorId) || vendedorId <= 0)) {
    throw new ErroDeRegra('Vendedor inválido.');
  }
  return { empresaId, vendedorId };
}

const ResultadoRpcSchema = z
  .object({
    success: z.boolean().optional(),
    status: z.string().optional(),
    error: z.string().optional(),
    message: z.string().optional(),
  })
  .passthrough();
export type ResultadoRpc = z.infer<typeof ResultadoRpcSchema>;

/** Lê o JSON devolvido pelas RPCs (que sinalizam falha de regra no corpo, sem lançar). */
export function lerResultadoRpc(dados: unknown): ResultadoRpc {
  const lido = ResultadoRpcSchema.safeParse(dados);
  if (!lido.success) throw new ErroDeRegra('Resposta inesperada do servidor.');
  return lido.data;
}

/** Mensagem de falha quando o JSON indica erro (`success:false`, `status:'error'` ou `error`). */
export function falhaDoResultado(r: ResultadoRpc): string | null {
  if (r.success === false || r.status === 'error' || r.error) {
    return r.error ?? r.message ?? 'A operação não foi concluída.';
  }
  return null;
}

/** Remove caracteres que quebrariam o filtro `or`/`ilike` do PostgREST. */
export function sanitizarBusca(busca: string): string {
  return busca.replace(/[%_,()*\\]/g, ' ').replace(/\s+/g, ' ').trim();
}
