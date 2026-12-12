import { useState } from 'react';
import { ClipboardList, Play } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { mensagemDeErroRelacionamento, useGerarBriefing } from '@/hooks/useInteligenciaRelacionamento';
import {
  ROTULO_TIPO_CONTATO,
  TIPOS_CONTATO_PLANEJADO,
  type TipoContatoPlanejado,
} from '@/types/relacionamento';

interface Props {
  contactId: string;
}

function Secao({ titulo, itens }: { titulo: string; itens: string[] }) {
  if (itens.length === 0) return null;
  return (
    <div>
      <p className="mb-1 text-xs font-medium text-muted-foreground">{titulo}</p>
      <ul className="space-y-0.5">
        {itens.map((item) => <li key={item} className="text-[11px]">• {item}</li>)}
      </ul>
    </div>
  );
}

/**
 * Briefing pré-contato: chama `generate_pre_contact_briefing`, que não tinha chamador — a
 * tabela `pre_contact_briefings` estava vazia e nenhuma tela a mostrava.
 *
 * A função monta o briefing a partir do perfil DISC vigente (dicas de abordagem), dos
 * interesses ativos (pontos de rapport) e das objeções abertas, e **grava** cada briefing
 * gerado: fica o registro de como o vendedor se preparou naquela data. Por isso é um botão.
 *
 * Quando o contato não tem DISC nem interesses, a função devolve os padrões dela ("Observe as
 * reações", "Pergunte sobre o dia", objeções Preço/Prazo/Aprovação) — o aviso abaixo explica
 * que é isso que está acontecendo, em vez de deixar o vendedor achar que é análise.
 */
export function BriefingPreContatoCard({ contactId }: Props) {
  const gerar = useGerarBriefing(contactId);
  const [tipo, setTipo] = useState<TipoContatoPlanejado>('ligacao');
  const briefing = gerar.data ?? null;

  const executar = () => {
    gerar.mutate(tipo, {
      onSuccess: (dados) => {
        if (!dados) {
          toast.error('A função não devolveu briefing para este contato.');
          return;
        }
        toast.success('Briefing gerado e registrado');
      },
      onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
    });
  };

  const semDisc = briefing !== null && !briefing.disc_profile;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-sm">
          <ClipboardList className="h-4 w-4 text-info" /> Briefing pré-contato
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        <div className="flex items-end gap-2">
          <div className="flex-1 space-y-1.5">
            <Label className="text-xs">Tipo de contato planejado</Label>
            <Select value={tipo} onValueChange={(v) => setTipo(v as TipoContatoPlanejado)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Tipo de contato planejado"><SelectValue /></SelectTrigger>
              <SelectContent>
                {TIPOS_CONTATO_PLANEJADO.map((t) => (
                  <SelectItem key={t} value={t} className="text-xs">{ROTULO_TIPO_CONTATO[t]}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <Button size="sm" className="h-8 gap-1.5" onClick={executar} disabled={gerar.isPending}>
            <Play className="h-3.5 w-3.5" />
            {gerar.isPending ? 'Gerando…' : 'Gerar'}
          </Button>
        </div>

        {!briefing && !gerar.isPending && (
          <p className="text-[11px] text-muted-foreground">
            Monta a preparação a partir do DISC vigente, dos interesses em comum e das objeções
            abertas, e guarda o briefing gerado.
          </p>
        )}

        {briefing && (
          <div className="space-y-3 rounded border p-3">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-semibold">{briefing.contact_name ?? 'Contato'}</p>
                {briefing.company_name && (
                  <p className="text-[11px] text-muted-foreground">{briefing.company_name}</p>
                )}
              </div>
              {briefing.disc_profile && (
                <Badge variant="outline" className="text-[10px]">DISC {briefing.disc_profile}</Badge>
              )}
            </div>

            {briefing.recommended_approach && (
              <p className="rounded bg-muted/40 p-2 text-[11px]">
                <strong>Abordagem:</strong> {briefing.recommended_approach}
              </p>
            )}

            <Secao titulo="Dicas de abordagem" itens={briefing.approach_tips} />
            <Secao titulo="Pontos de rapport" itens={briefing.rapport_points} />
            <Secao titulo="Perguntas-chave" itens={briefing.key_questions} />
            <Secao titulo="Objeções esperadas" itens={briefing.anticipated_objections} />

            {semDisc && (
              <p className="rounded border border-warning/30 bg-warning/5 p-2 text-[11px]">
                Este contato não tem avaliação DISC vigente, então as dicas de abordagem são as
                genéricas da função. Grave o placar DISC para o briefing virar específico.
              </p>
            )}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
