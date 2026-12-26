import { format } from 'date-fns';
import { Brain, ShieldCheck } from 'lucide-react';
import { DISC_PROFILES } from '@/data/discAdvancedData';
import type { Tables } from '@/integrations/supabase/types';

export type LeituraVak = Pick<
  Tables<'vak_analysis_history'>,
  'visual_score' | 'auditory_score' | 'kinesthetic_score' | 'digital_score'
>;

interface Props {
  disc?: Tables<'disc_analysis_history'>;
  discProfileCadastro?: string;
  vak: LeituraVak[];
  consentLogs: Tables<'social_consent_audit'>[];
}

const SEM_ANALISE = 'Ainda não há análise comportamental para este contato — gere o perfil na aba Comportamental.';
const TITULO = 'text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-4 flex items-center gap-2';

export function SecoesComportamentais({ disc, discProfileCadastro, vak, consentLogs }: Props) {
  const perfil = disc?.primary_profile || discProfileCadastro;
  const guia = perfil && perfil in DISC_PROFILES ? DISC_PROFILES[perfil as keyof typeof DISC_PROFILES] : null;
  const indicadores = Array.isArray(disc?.behavior_indicators) ? disc.behavior_indicators : [];
  // A análise grava uma linha por interação, zerada quando não há termo sensorial:
  // a média considera só as linhas com sinal (olhar só a última esconderia o resto).
  const leiturasVak = vak.filter((l) => l.visual_score + l.auditory_score + l.kinesthetic_score + (l.digital_score ?? 0) > 0);
  const media = (campo: keyof LeituraVak) =>
    leiturasVak.reduce((soma, l) => soma + (l[campo] ?? 0), 0) / leiturasVak.length;
  const sistemas = [
    { nome: 'Visual', campo: 'visual_score' },
    { nome: 'Auditivo', campo: 'auditory_score' },
    { nome: 'Cinestésico', campo: 'kinesthetic_score' },
    { nome: 'Digital', campo: 'digital_score' },
  ] as const;

  return (
    <>
      <section className="mb-8">
        <h2 className={TITULO}>
          <Brain className="h-5 w-5 text-primary" /> Análise DISC
        </h2>

        {disc ? (
          <>
            <div className="grid grid-cols-4 gap-4 mb-4">
              {[
                { nome: 'Dominância (D)', valor: disc.dominance_score },
                { nome: 'Influência (I)', valor: disc.influence_score },
                { nome: 'Estabilidade (S)', valor: disc.steadiness_score },
                { nome: 'Conformidade (C)', valor: disc.conscientiousness_score },
              ].map((s) => (
                <div key={s.nome} className="text-center p-4 bg-primary/5 rounded-lg">
                  <div className="text-2xl font-bold text-primary">{s.valor}%</div>
                  <div className="text-sm text-muted-foreground">{s.nome}</div>
                </div>
              ))}
            </div>
            <div className="bg-muted/30 p-4 rounded-lg border border-border/50 space-y-2 text-sm">
              <p><strong>Perfil Principal:</strong> {disc.primary_profile}</p>
              <p><strong>Perfil Secundário:</strong> {disc.secondary_profile || 'Não identificado'}</p>
              {disc.profile_summary && <p className="leading-relaxed text-foreground/80">{disc.profile_summary}</p>}
            </div>
          </>
        ) : (
          <>
            <p className="text-sm text-muted-foreground italic">{SEM_ANALISE}</p>
            {discProfileCadastro && (
              <p className="text-sm mt-2"><strong>Perfil informado no cadastro:</strong> {discProfileCadastro}</p>
            )}
          </>
        )}
      </section>

      {indicadores.length > 0 && (
        <section className="mb-8">
          <h2 className={TITULO}>Indicadores Comportamentais Detectados</h2>
          <ul className="list-disc pl-6 space-y-2">
            {indicadores.map((indicador, i) => (
              <li key={i} className="text-foreground">{String(indicador)}</li>
            ))}
          </ul>
        </section>
      )}

      {guia && (
        <section className="mb-8">
          <h2 className={TITULO}>Linguagem para o perfil {perfil}</h2>
          <p className="text-xs text-muted-foreground mb-3">
            Orientação geral do método DISC para este perfil; não é uma análise individual deste contato.
          </p>
          <p className="text-sm"><strong>Palavras que ajudam:</strong> {guia.powerWords.join(', ')}</p>
          <p className="text-sm mt-2"><strong>Palavras a evitar:</strong> {guia.avoidWords.join(', ')}</p>
        </section>
      )}

      <section className="mb-8">
        <h2 className={TITULO}>Perfil VAK (Sistemas Representacionais)</h2>
        {leiturasVak.length > 0 ? (
          <>
            <div className="grid grid-cols-4 gap-4">
              {sistemas.map((s) => (
                <div key={s.nome} className="text-center p-4 bg-primary/5 rounded-lg">
                  <div className="text-2xl font-bold text-primary">{Math.round(media(s.campo))}%</div>
                  <div className="text-sm text-muted-foreground">{s.nome}</div>
                </div>
              ))}
            </div>
            <p className="text-xs text-muted-foreground mt-2">
              Média de {leiturasVak.length} registro(s) com termos sensoriais.
            </p>
          </>
        ) : (
          <p className="text-sm text-muted-foreground italic">{SEM_ANALISE}</p>
        )}
      </section>

      <section className="mb-8 p-4 bg-info/5 rounded-xl border border-info/20">
        <h3 className="text-xs font-bold uppercase text-info mb-3 flex items-center gap-2">
          <ShieldCheck className="h-4 w-4" /> Registro de Conformidade (Audit Log)
        </h3>
        <div className="space-y-3">
          {consentLogs.length > 0 ? (
            consentLogs.map((log) => (
              <div key={log.id} className="text-[11px] border-b border-info/20 pb-2 last:border-0 last:pb-0">
                <div className="flex justify-between mb-1">
                  <span className="text-muted-foreground">Rede/Fonte:</span>
                  <span className="font-medium uppercase">{log.network || 'Não informado'}</span>
                </div>
                <div className="flex justify-between mb-1">
                  <span className="text-muted-foreground">Tipo:</span>
                  <span className="font-medium">{log.consent_type || 'Não informado'}</span>
                </div>
                <div className="flex justify-between mb-1">
                  <span className="text-muted-foreground">Data:</span>
                  <span className="font-medium">{log.created_at ? format(new Date(log.created_at), 'dd/MM/yyyy HH:mm') : 'Não informado'}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-muted-foreground">IP de Registro:</span>
                  <span className="font-mono text-[9px]">{String(log.ip_address || 'Não informado')}</span>
                </div>
              </div>
            ))
          ) : (
            <p className="text-[11px] text-muted-foreground">Nenhum consentimento registrado para este contato.</p>
          )}
        </div>
      </section>
    </>
  );
}
