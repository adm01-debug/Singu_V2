/**
 * Textos da carteira (selos, contagem de saída, vereditos da pesquisa e erros das RPCs).
 * Funções puras: a regra do texto fica testável sem montar componente.
 */
import type { CarteiraSelo, Veredito } from '@/types/carteira';

export type TomSelo = 'neutro' | 'sucesso' | 'atencao' | 'perigo' | 'info';

export interface SeloTexto {
  texto: string;
  tom: TomSelo;
  dica?: string;
}

export const dias = (n: number): string => (Math.abs(n) === 1 ? `${n} dia` : `${n} dias`);

export function formatarDataBr(valor: string | null | undefined): string {
  if (!valor) return '—';
  const [ano, mes, dia] = valor.slice(0, 10).split('-');
  return ano && mes && dia ? `${dia}/${mes}/${ano}` : '—';
}

type SeloBase = Pick<
  CarteiraSelo,
  'situacao' | 'dias_sem_compra' | 'dias_na_carteira' | 'protegida' | 'protecao_expira_em'
  | 'dias_para_sair' | 'saida_tipo' | 'rodizio_trava'
> & { eh_sua?: boolean };

/** Selo de situação: ex-cliente / ativo / prospect; sem compras no Singu, "sem dados de compra". */
export function selosSituacao(selo: SeloBase): SeloTexto[] {
  const onde = selo.eh_sua === false ? 'Na carteira' : 'Na sua carteira';
  const naCarteira: SeloTexto | null = selo.dias_na_carteira === null
    ? null
    : { texto: `${onde} há ${dias(selo.dias_na_carteira)}`, tom: 'info' };

  switch (selo.situacao) {
    case 'EX_CLIENTE':
      return [{ texto: `Ex-cliente há ${dias(selo.dias_sem_compra ?? 0)}`, tom: 'atencao',
        dica: 'Dias desde a última compra' }];
    case 'ATIVO':
      return [{ texto: `Última compra há ${dias(selo.dias_sem_compra ?? 0)}`, tom: 'sucesso' }];
    case 'PROSPECT':
      return naCarteira ? [{ ...naCarteira, dica: 'Prospect: nunca comprou' }] : [{ texto: 'Prospect', tom: 'info' }];
    case 'SEM_DADOS_COMPRA':
    default:
      return [
        { texto: 'Sem dados de compra', tom: 'neutro',
          dica: 'Nenhuma compra chegou ao Singu ainda; não dá para dizer se é ativo, ex-cliente ou prospect' },
        ...(naCarteira ? [naCarteira] : []),
      ];
  }
}

/** Contagem de saída da carteira (ou a proteção, que substitui a contagem). */
export function seloSaida(selo: SeloBase): SeloTexto | null {
  if (selo.protegida) {
    return { texto: `Protegida até ${formatarDataBr(selo.protecao_expira_em)}`, tom: 'sucesso',
      dica: 'Não sai no rodízio enquanto a proteção valer' };
  }
  if (selo.dias_para_sair === null || selo.saida_tipo === null) return null;

  const onde = selo.eh_sua === false ? 'da carteira' : 'da sua carteira';
  if (selo.saida_tipo === 'VALIDACAO_IC') {
    return selo.dias_para_sair > 0
      ? { texto: `Vai para a validação da IC em ${dias(selo.dias_para_sair)}`, tom: 'info' }
      : { texto: 'Em validação da Inteligência Comercial', tom: 'info' };
  }

  const suspenso = selo.rodizio_trava !== null;
  const base = selo.dias_para_sair > 0
    ? `Sai ${onde} em ${dias(selo.dias_para_sair)}`
    : `Sai ${onde} na próxima rodada`;
  const tom: TomSelo = suspenso ? 'neutro' : selo.dias_para_sair <= 30 ? 'perigo' : selo.dias_para_sair <= 90 ? 'atencao' : 'neutro';
  return {
    texto: suspenso ? `${base} (rodízio suspenso)` : base,
    tom,
    dica: suspenso ? 'O rodízio automático está suspenso: a saída só acontece quando o gestor liberar' : undefined,
  };
}

export const VEREDITO_TEXTO: Record<Veredito, { titulo: string; descricao: string; tom: TomSelo }> = {
  NAO_CADASTRADA: { titulo: 'Não cadastrada', descricao: 'Você pode cadastrar esta empresa na sua carteira.', tom: 'sucesso' },
  SUA: { titulo: 'Já é sua', descricao: 'Esta empresa está na sua carteira.', tom: 'info' },
  DE_OUTRO_VENDEDOR: { titulo: 'De outro vendedor', descricao: 'Esta empresa está na carteira de outro vendedor.', tom: 'atencao' },
  SEM_RESPONSAVEL: { titulo: 'Sem responsável', descricao: 'Já cadastrada e sem vendedor: fica com o gestor. Fale com ele.', tom: 'neutro' },
  FORA_DO_PERFIL: { titulo: 'Fora do perfil', descricao: 'Já cadastrada, fora do perfil. Fale com o gestor.', tom: 'perigo' },
};

const ERROS: Record<string, string> = {
  NAO_AUTENTICADO: 'Sua sessão expirou. Entre de novo.',
  SEM_VINCULO_VENDEDOR: 'Seu login não está ligado a um vendedor. Peça ao administrador para fazer a ligação.',
  CLIENTE_NAO_ENCONTRADO: 'Cliente não encontrado.',
  FORA_DA_SUA_CARTEIRA: 'Só dá para proteger cliente da sua própria carteira.',
  CLIENTE_ATIVO: 'Cliente ativo não ocupa vaga: ele já não sai no rodízio.',
  JA_PROTEGIDA: 'Esta empresa já está protegida.',
  JA_FOI_PROTEGIDA: 'Esta empresa já usou a proteção neste ciclo. Só pode ser protegida de novo depois de uma nova compra.',
  LIMITE_ATINGIDO: 'Você já tem o máximo de empresas protegidas. Retire a proteção de outra para liberar uma vaga.',
  SEM_PROTECAO_ATIVA: 'Esta empresa não está protegida.',
  SEM_PERMISSAO: 'Você não tem permissão para esta ação.',
  MOTIVO_OBRIGATORIO: 'Informe o motivo da reprovação.',
  VALIDACAO_NAO_ENCONTRADA: 'Validação não encontrada.',
  VALIDACAO_JA_DECIDIDA: 'Esta validação já foi decidida por outra pessoa.',
  TERMO_CURTO: 'Digite pelo menos 4 letras do nome ou o CNPJ completo.',
  CNPJ_INVALIDO: 'O CNPJ precisa ter 14 dígitos.',
  LIMITE_CONSULTAS: 'Limite de 30 consultas a cada 10 minutos. Tente de novo em alguns minutos.',
};

export function mensagemErroCarteira(code: string | undefined, fallback = 'Não foi possível concluir a ação.'): string {
  return (code && ERROS[code]) || fallback;
}
