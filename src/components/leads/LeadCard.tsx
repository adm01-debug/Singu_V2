import { Link } from 'react-router-dom';
import { Building2, Mail, Phone, User, ExternalLink } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Card, CardContent } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import {
  DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import {
  nomeDoLead, ROTULO_STATUS, STATUS_APLICAVEIS,
  type LeadLinha, type StatusLead,
} from '@/hooks/useLeads';
import { LeadEntrada } from '@/components/leads/LeadEntrada';

const ESTILO_STATUS: Record<StatusLead, string> = {
  novo: 'border-primary/30 bg-primary/5 text-primary',
  contatado: 'border-primary/30 bg-primary/5 text-primary',
  qualificando: 'border-warning/30 bg-warning/5 text-warning',
  qualificado: 'border-success/30 bg-success/5 text-success',
  desqualificado: 'border-destructive/30 bg-destructive/5 text-destructive',
  convertido: 'border-success/30 bg-success/10 text-success',
};

function dataCurta(valor: string | null): string | null {
  if (!valor) return null;
  const d = new Date(valor);
  return Number.isNaN(d.getTime()) ? null : format(d, "dd 'de' MMM 'de' yyyy", { locale: ptBR });
}

type Props = {
  lead: LeadLinha;
  aoMudarStatus: (lead: LeadLinha, status: StatusLead) => void;
  salvando: boolean;
  gestor?: boolean;
};

export function LeadCard({ lead, aoMudarStatus, salvando, gestor = false }: Props) {
  const criadoEm = dataCurta(lead.criadoEm);
  const nome = nomeDoLead(lead);

  return (
    <Card>
      <CardContent className="p-4 space-y-3">
        <div className="flex items-start justify-between gap-3 flex-wrap">
          <div className="min-w-0 space-y-1">
            <div className="flex items-center gap-2 min-w-0">
              <User className="h-4 w-4 text-muted-foreground shrink-0" aria-hidden="true" />
              {lead.contactId && lead.abreContato ? (
                <Link to={`/contatos/${lead.contactId}`} className="text-sm font-medium truncate hover:underline">
                  {nome}
                </Link>
              ) : (
                <span className="text-sm font-medium truncate">{nome}</span>
              )}
              {lead.codigo && (
                <span className="text-[10px] text-muted-foreground tabular-nums shrink-0">{lead.codigo}</span>
              )}
            </div>
            {lead.empresaNome && (
              <div className="flex items-center gap-2 min-w-0">
                <Building2 className="h-3.5 w-3.5 text-muted-foreground shrink-0" aria-hidden="true" />
                {lead.companyId ? (
                  <Link to={`/empresas/${lead.companyId}`} className="text-xs text-muted-foreground truncate hover:underline">
                    {lead.empresaNome}
                  </Link>
                ) : (
                  <span className="text-xs text-muted-foreground truncate">{lead.empresaNome}</span>
                )}
              </div>
            )}
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <Badge variant="outline" className={`text-[10px] ${ESTILO_STATUS[lead.status]}`}>
              {ROTULO_STATUS[lead.status]}
            </Badge>
            {lead.meu && <DropdownMenu>
              <DropdownMenuTrigger asChild>
                <Button size="sm" variant="outline" disabled={salvando}>
                  Mudar status
                </Button>
              </DropdownMenuTrigger>
              <DropdownMenuContent align="end">
                {STATUS_APLICAVEIS.filter((s) => s !== lead.status).map((s) => (
                  <DropdownMenuItem key={s} onSelect={() => aoMudarStatus(lead, s)}>
                    {ROTULO_STATUS[s]}
                  </DropdownMenuItem>
                ))}
              </DropdownMenuContent>
            </DropdownMenu>}
          </div>
        </div>

        <div className="flex items-center gap-4 flex-wrap text-[11px] text-muted-foreground">
          {lead.contatoEmail && (
            <span className="flex items-center gap-1 min-w-0">
              <Mail className="h-3 w-3 shrink-0" aria-hidden="true" />
              <span className="truncate">{lead.contatoEmail}</span>
            </span>
          )}
          {lead.contatoTelefone && (
            <span className="flex items-center gap-1">
              <Phone className="h-3 w-3" aria-hidden="true" />
              {lead.contatoTelefone}
            </span>
          )}
          {lead.origem && <span>Origem: {lead.origem}</span>}
          {lead.etapa && <span>Etapa: {lead.etapa}</span>}
          {criadoEm && <span>Criado em {criadoEm}</span>}
        </div>

        {lead.status === 'desqualificado' && lead.motivoDesqualificacao && (
          <p className="text-[11px] text-muted-foreground rounded-md bg-muted/40 px-2 py-1">
            Motivo: {lead.motivoDesqualificacao}
          </p>
        )}

        {lead.entrada && <LeadEntrada lead={lead} entrada={lead.entrada} gestor={gestor} />}

        {lead.companyId && (
          <Link
            to={`/empresas/${lead.companyId}`}
            className="inline-flex items-center gap-1 text-[11px] text-primary hover:underline"
          >
            Abrir ficha da empresa
            <ExternalLink className="h-3 w-3" aria-hidden="true" />
          </Link>
        )}
      </CardContent>
    </Card>
  );
}
