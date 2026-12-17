import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import {
  AlertCircle, Eye, FilePlus2, FileText, PencilLine, RefreshCw, ScrollText, Trash2, UserRound,
} from 'lucide-react';
import { formatDistanceToNow } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { useTrilhaAtividades, type AtividadeRegistrada, type EscopoTrilha } from '@/hooks/useTrilhaAtividades';

/** Rótulo em português para cada `activities.type` gravado hoje. */
const ROTULOS: Record<string, string> = {
  contact_created: 'Contato criado',
  contact_updated: 'Contato alterado',
  contact_deleted: 'Contato excluído',
  contact_viewed: 'Contato consultado',
  company_created: 'Empresa criada',
  company_updated: 'Empresa alterada',
  company_deleted: 'Empresa excluída',
  company_viewed: 'Empresa consultada',
  interaction_created: 'Interação registrada',
  note_added: 'Nota adicionada',
};

const ICONES: Record<string, typeof Eye> = {
  created: FilePlus2,
  updated: PencilLine,
  deleted: Trash2,
  viewed: Eye,
  added: FileText,
};

function iconeDe(tipo: string) {
  const sufixo = tipo.split('_').pop() ?? '';
  return ICONES[sufixo] ?? ScrollText;
}

function corDe(tipo: string): string {
  if (tipo.endsWith('_deleted')) return 'bg-destructive/10 text-destructive border-destructive/20';
  if (tipo.endsWith('_created')) return 'bg-success/10 text-success border-success/20';
  if (tipo.endsWith('_updated')) return 'bg-warning/10 text-warning border-warning/20';
  return 'bg-muted text-muted-foreground border-border';
}

function rotuloDe(tipo: string): string {
  return ROTULOS[tipo] ?? tipo.replace(/_/g, ' ');
}

function LinhaDaTrilha({ atividade }: { atividade: AtividadeRegistrada }) {
  const Icone = iconeDe(atividade.tipo);
  return (
    <li className="flex items-start gap-3 py-2.5 border-b border-border/50 last:border-0">
      <span className={`mt-0.5 shrink-0 rounded-lg border p-1.5 ${corDe(atividade.tipo)}`}>
        <Icone className="h-3.5 w-3.5" />
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-2">
          <span className="text-sm font-medium text-foreground">{rotuloDe(atividade.tipo)}</span>
          {atividade.quantidade_registros !== null && (
            <Badge variant="outline" className="text-[10px]">
              {atividade.quantidade_registros} registro(s)
            </Badge>
          )}
        </div>
        {atividade.descricao && (
          <p className="mt-0.5 text-xs text-muted-foreground break-words">{atividade.descricao}</p>
        )}
        {atividade.motivo && (
          <p className="mt-0.5 text-xs text-muted-foreground">Motivo: {atividade.motivo}</p>
        )}
        <p className="mt-1 flex items-center gap-1.5 text-[11px] text-muted-foreground">
          <UserRound className="h-3 w-3" />
          {atividade.autor_nome ?? 'Autor sem perfil visível'}
          <span aria-hidden>·</span>
          <time dateTime={atividade.criada_em}>
            {formatDistanceToNow(new Date(atividade.criada_em), { addSuffix: true, locale: ptBR })}
          </time>
        </p>
      </div>
    </li>
  );
}

export interface TrilhaAtividadesCardProps {
  escopo: EscopoTrilha;
  titulo?: string;
  limite?: number;
}

/**
 * Mostra o que a tabela `activities` registrou: quem criou, alterou, excluiu ou
 * consultou o cadastro, e quando. Até esta tela existir, a trilha era gravada e
 * nunca lida (auditoria 14/12, itens BANC-090 e VEND-082).
 */
export function TrilhaAtividadesCard({ escopo, titulo, limite = 50 }: TrilhaAtividadesCardProps) {
  const { data, isLoading, isError, error, refetch, isFetching } = useTrilhaAtividades(escopo, limite);
  const nome = titulo ?? (escopo.tipo === 'global' ? 'Trilha de atividades' : 'Trilha deste cadastro');

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between gap-2 pb-3">
        <CardTitle className="flex items-center gap-2 text-sm">
          <ScrollText className="h-4 w-4 text-muted-foreground" />
          {nome}
          {data && data.length > 0 && <Badge variant="secondary">{data.length}</Badge>}
        </CardTitle>
        <Button
          variant="ghost"
          size="sm"
          onClick={() => refetch()}
          disabled={isFetching}
          aria-label="Atualizar trilha"
        >
          <RefreshCw className={`h-3.5 w-3.5 ${isFetching ? 'animate-spin' : ''}`} />
        </Button>
      </CardHeader>
      <CardContent>
        {isLoading && (
          <div className="space-y-3" aria-busy="true">
            {[0, 1, 2].map((i) => <Skeleton key={i} className="h-12 w-full" />)}
          </div>
        )}

        {!isLoading && isError && (
          <div className="space-y-3 py-4 text-center">
            <AlertCircle className="mx-auto h-7 w-7 text-destructive" />
            <p className="text-sm font-medium">Não foi possível carregar a trilha</p>
            <p className="text-xs text-muted-foreground">
              {error instanceof Error ? error.message : 'Erro desconhecido'}
            </p>
            <Button variant="outline" size="sm" onClick={() => refetch()}>
              <RefreshCw className="mr-1.5 h-3 w-3" />
              Tentar de novo
            </Button>
          </div>
        )}

        {!isLoading && !isError && (data?.length ?? 0) === 0 && (
          <p className="py-6 text-center text-sm text-muted-foreground">
            Nada registrado ainda. Criações, alterações, exclusões e consultas aparecem aqui.
          </p>
        )}

        {!isLoading && !isError && data && data.length > 0 && (
          <ul className="divide-y-0" aria-live="polite">
            {data.map((atividade) => <LinhaDaTrilha key={atividade.id} atividade={atividade} />)}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}

export default TrilhaAtividadesCard;
