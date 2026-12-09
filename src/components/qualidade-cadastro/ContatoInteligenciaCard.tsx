import { useState } from 'react';
import { Loader2, Sparkles } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  useGerarBriefing,
  useSugestoesRapport,
  type BriefingGerado,
  type SugestaoRapport,
} from '@/hooks/useQualidadeOperacao';
import { TIPOS_CONTATO_BRIEFING } from '@/hooks/qualidadeCadastro.regras';
import type { ContatoBusca } from '@/hooks/useQualidadeCadastro';
import { SeletorContato } from './SeletorEntidade';

const ROTULOS_TIPO: Record<(typeof TIPOS_CONTATO_BRIEFING)[number], string> = {
  call: 'Ligação',
  meeting: 'Reunião',
  email: 'E-mail',
  whatsapp: 'WhatsApp',
  visit: 'Visita',
};

function Lista({ titulo, itens }: { titulo: string; itens: string[] }) {
  if (itens.length === 0) return null;
  return (
    <div>
      <p className="text-sm font-medium">{titulo}</p>
      <ul className="list-disc pl-5 text-sm text-muted-foreground">
        {itens.map((i) => (
          <li key={i}>{i}</li>
        ))}
      </ul>
    </div>
  );
}

function ResultadoBriefing({ b }: { b: BriefingGerado }) {
  return (
    <div className="space-y-3 rounded-md border p-3">
      <div className="flex flex-wrap items-center gap-2">
        <p className="font-medium">{b.contact_name}</p>
        {b.company_name && <span className="text-sm text-muted-foreground">{b.company_name}</span>}
        <Badge variant="secondary">Perfil DISC: {b.disc_profile ?? 'não avaliado'}</Badge>
      </div>
      <p className="text-sm">{b.recommended_approach}</p>
      <Lista titulo="Dicas de abordagem" itens={b.approach_tips} />
      <Lista titulo="Pontos de rapport" itens={b.rapport_points} />
      <Lista titulo="Perguntas-chave" itens={b.key_questions} />
      <Lista titulo="Objeções previstas" itens={b.anticipated_objections} />
    </div>
  );
}

function ResultadoRapport({ r }: { r: SugestaoRapport }) {
  return (
    <div className="space-y-3 rounded-md border p-3">
      <Badge>Rapport atual: {r.rapport_score}/100</Badge>
      <Lista titulo="Como espelhar" itens={r.mirroring_tips} />
      <Lista titulo="Para puxar conversa" itens={r.conversation_starters} />
      <Lista titulo="Evitar" itens={r.topics_to_avoid} />
    </div>
  );
}

export function ContatoInteligenciaCard() {
  const [contato, setContato] = useState<ContatoBusca | null>(null);
  const [tipo, setTipo] = useState<string>('call');
  const briefing = useGerarBriefing();
  const rapport = useSugestoesRapport();

  const escolher = (c: ContatoBusca) => {
    setContato(c);
    briefing.reset();
    rapport.reset();
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Preparar contato</CardTitle>
        <CardDescription>
          Gera o briefing antes de falar com o contato e sugestões para criar rapport. O briefing fica salvo no histórico
          do contato (cada geração cria um novo) e só vale para contatos da sua carteira.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <SeletorContato selecionadoId={contato?.id ?? null} aoEscolher={escolher} />
        {contato && (
          <div className="space-y-4">
            <p className="text-sm font-medium">{contato.full_name ?? 'Sem nome'}</p>
            <div className="flex flex-wrap items-end gap-3">
              <div className="space-y-1">
                <Label htmlFor="brief-tipo">Tipo de contato planejado</Label>
                <Select value={tipo} onValueChange={setTipo} disabled={briefing.isPending}>
                  <SelectTrigger id="brief-tipo" className="w-44">
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent>
                    {TIPOS_CONTATO_BRIEFING.map((t) => (
                      <SelectItem key={t} value={t}>
                        {ROTULOS_TIPO[t]}
                      </SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
              <Button disabled={briefing.isPending} onClick={() => briefing.mutate({ contatoId: contato.id, tipo })}>
                {briefing.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
                Gerar briefing
              </Button>
              <Button variant="outline" disabled={rapport.isPending} onClick={() => rapport.mutate(contato.id)}>
                {rapport.isPending ? (
                  <Loader2 className="mr-2 h-4 w-4 animate-spin" />
                ) : (
                  <Sparkles className="mr-2 h-4 w-4" />
                )}
                Sugestões de rapport
              </Button>
            </div>
            {briefing.data && <ResultadoBriefing b={briefing.data} />}
            {rapport.data && <ResultadoRapport r={rapport.data} />}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
