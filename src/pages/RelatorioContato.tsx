import { useParams } from "react-router-dom";
import { useEffect, useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { useAuth } from "@/hooks/useAuth";
import { queryExternalData } from "@/lib/externalData";
import { Button } from "@/components/ui/button";
import { Printer, FileSpreadsheet, Edit3, Save } from "lucide-react";
import { BackButton } from "@/components/navigation/BackButton";
import { format } from "date-fns";
import { ptBR } from "date-fns/locale";
import { logger } from "@/lib/logger";
import { ReportHistorySection } from "./relatorio/ReportHistorySection";
import { InsightsHistorico, type ReportInsights } from "./relatorio/InsightsHistorico";
import { SecoesComportamentais, type LeituraVak } from "./relatorio/SecoesComportamentais";
import { NeuromarketingTimeline } from "@/components/crm/behavior/NeuromarketingTimeline";
import { Textarea } from "@/components/ui/textarea";
import { toast } from "sonner";
import { Brain, Target, UserPlus } from "lucide-react";
import type { Tables } from '@/integrations/supabase/types';

interface ContactBehavior {
  preferredChannel?: string;
  discProfile?: string;
  discBlend?: string;
  discConfidence?: number;
  [key: string]: unknown;
}

 interface ContactReport {
   contact: Tables<'contacts'>;
   interactions: Tables<'interactions'>[];
    discHistory: Tables<'disc_analysis_history'>[];
    consentLogs: Tables<'social_consent_audit'>[];
    vak: LeituraVak | null;
    insights: ReportInsights;
    overrides?: {
      insights_data: Partial<ReportInsights> | null;
      custom_scripts: Record<string, string> | null;
    };
 }

const RelatorioContato = () => {
  const { id } = useParams<{ id: string }>();
  const { user } = useAuth();
  const [data, setData] = useState<ContactReport | null>(null);
  const [editingInsights, setEditingInsights] = useState(false);
  const [editedInsights, setEditedInsights] = useState<ContactReport['insights'] | null>(null);
  const [customScripts, setCustomScripts] = useState<Record<string, string>>({});
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (!id || !user) return;
    let cancelled = false;
    const fetchData = async () => {
      try {
        // Fetch all local data in parallel, then fall back to external if each is empty
        const [
          { data: localContact },
          { data: localInteractions },
          { data: localDisc },
          { data: localVak },
        ] = await Promise.all([
          supabase.from("contacts").select("*").eq("id", id).eq("user_id", user.id).maybeSingle(),
          supabase.from("interactions").select("id, type, content, created_at").eq("contact_id", id).eq("user_id", user.id).order("created_at", { ascending: false }).limit(500),
          supabase.from("disc_analysis_history").select("*").eq("contact_id", id).eq("user_id", user.id).order("analyzed_at", { ascending: false }).limit(50),
          supabase.from("vak_analysis_history").select("visual_score, auditory_score, kinesthetic_score, digital_score").eq("contact_id", id).eq("user_id", user.id).order("created_at", { ascending: false }).limit(1),
        ]);

        if (cancelled) return;

        let contact: Tables<'contacts'> | null = localContact;
        if (!contact) {
          const { data: extContact } = await queryExternalData<Tables<'contacts'>>({ table: 'contacts', filters: [{ type: 'eq', column: 'id', value: id }, { type: 'eq', column: 'user_id', value: user.id }] });
          contact = extContact?.[0] || null;
        }

        let interactions: Tables<'interactions'>[] = (localInteractions as unknown as Tables<'interactions'>[]) || [];
        if (interactions.length === 0) {
          const { data: extInteractions } = await queryExternalData<Tables<'interactions'>>({ table: 'interactions', filters: [{ type: 'eq', column: 'contact_id', value: id }, { type: 'eq', column: 'user_id', value: user.id }], order: { column: 'created_at', ascending: false } });
          interactions = extInteractions || [];
        }

        let discHistory = localDisc || [];
        if (discHistory.length === 0) {
          const { data: extDisc } = await queryExternalData<Tables<'disc_analysis_history'>>({ table: 'disc_analysis_history', filters: [{ type: 'eq', column: 'contact_id', value: id }, { type: 'eq', column: 'user_id', value: user.id }], order: { column: 'analyzed_at', ascending: false } });
          discHistory = extDisc || [];
        }

        if (cancelled) return;

        if (!contact) {
          setData(null);
          return;
        }
         const recurringObjections = interactions
           .filter(i => i.content?.toLowerCase().includes('objeção') || i.content?.toLowerCase().includes('não gostou'))
           .map(i => i.content)
           .slice(0, 3);

         const topPreferences = interactions
           .filter(i => i.content?.toLowerCase().includes('preferência') || i.content?.toLowerCase().includes('gosta'))
           .map(i => i.content)
           .slice(0, 3);

        // Fetch overrides
        const { data: overrides } = await supabase
          .from("contact_report_overrides")
          .select("*")
          .eq("contact_id", id)
          .maybeSingle();

        // Fetch consent logs
        const { data: consentLogs } = await supabase
          .from("social_consent_audit")
          .select("*")
          .eq("contact_id", id)
          .eq("user_id", user.id)
          .order("created_at", { ascending: false })
          .limit(100);

        if (cancelled) return;

        const defaultInsights: ReportInsights = {
          recurringObjections: recurringObjections.filter((o): o is string => o !== null),
          topPreferences: topPreferences.filter((p): p is string => p !== null),
          preferredTone: '',
          communicationRecommendations: []
        };

        const savedInsights = overrides?.insights_data as Partial<ContactReport['insights']> | null;
        const mergedInsights = savedInsights ? {
          ...defaultInsights,
          ...savedInsights
        } : defaultInsights;

        setData({
          contact,
          interactions,
          discHistory,
          vak: localVak?.[0] ?? null,
          consentLogs: consentLogs || [],
          insights: defaultInsights,
          overrides: overrides
            ? {
                insights_data: (overrides.insights_data ?? null) as Partial<ContactReport['insights']> | null,
                custom_scripts: (overrides.custom_scripts ?? null) as Record<string, string> | null,
              }
            : undefined
        });

        setEditedInsights(mergedInsights);
        setCustomScripts((overrides?.custom_scripts as Record<string, string>) || {
          main_script: `Olá ${contact.first_name}, tudo bem? Queria retomar a nossa conversa. Podemos marcar um horário nesta semana?`
        });
      } catch (error) {
        if (cancelled) return;
        const msg = error instanceof Error ? error.message : 'Unknown error';
        logger.error('Error fetching report data:', { error: msg });
        setData(null);
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    fetchData();
    return () => { cancelled = true; };
  // eslint-disable-next-line react-hooks/exhaustive-deps -- deps estáveis (storage keys/user id/refs) — adicionar causaria re-execução desnecessária ou loop
  }, [id]);

   const handlePrint = () => window.print();
 
  const handleSaveOverrides = async () => {
    if (!id || !editedInsights) return;
    setSaving(true);
    try {
      const { error } = await supabase
        .from("contact_report_overrides")
        .upsert({
          contact_id: id,
          insights_data: editedInsights,
          custom_scripts: customScripts,
          updated_at: new Date().toISOString()
        }, { onConflict: 'contact_id' });

      if (error) throw error;
      toast.success("Alterações salvas com sucesso");
      setEditingInsights(false);
    } catch (error) {
      logger.error('Error saving overrides:', error);
      toast.error("Erro ao salvar alterações");
    } finally {
      setSaving(false);
    }
  };

  const handleExportCSV = () => {
     if (!data?.contact) return;
     const rows = [
       ["Campo", "Valor"],
       ["Nome", contactName],
       ["WhatsApp", data.contact.whatsapp || ""],
       ["Email", data.contact.email || ""],
       ["Relationship Score", data.contact.relationship_score || ""],
       ["Tom Preferido", editedInsights?.preferredTone || ""],
       ["Objeções Recorrentes", editedInsights?.recurringObjections.join(" | ") || ""],
       ["Preferências", editedInsights?.topPreferences.join(" | ") || ""],
     ];
     const csvContent = "data:text/csv;charset=utf-8," + rows.map(e => e.join(",")).join("\n");
     const encodedUri = encodeURI(csvContent);
     const link = document.createElement("a");
     link.setAttribute("href", encodedUri);
     link.setAttribute("download", `relatorio_${id}.csv`);
     document.body.appendChild(link);
     link.click();
     document.body.removeChild(link);
     toast.success("CSV exportado com sucesso");
   };

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <p>Carregando relatório...</p>
      </div>
    );
  }

  if (!data?.contact) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <p>Contato não encontrado</p>
      </div>
    );
  }

  const { contact, interactions, discHistory } = data;
  const behavior = (contact.behavior || {}) as ContactBehavior;
  const latestDisc = discHistory[0];

  const contactName = `${contact.first_name} ${contact.last_name}`.trim();

  return (
    <div className="min-h-screen bg-background">
      {/* Header com botões (não imprime) */}
      <div className="print:hidden bg-background border-b p-4 flex items-center justify-between sticky top-0 z-10">
        <BackButton to={`/contatos/${id}`} label="Voltar ao contato" />
         <div className="flex gap-2 flex-wrap">
          {editingInsights ? (
            <Button variant="default" onClick={handleSaveOverrides} disabled={saving}>
              <Save className="h-4 w-4 mr-2" />
              {saving ? "Salvando..." : "Salvar Alterações"}
            </Button>
          ) : (
            <Button variant="outline" onClick={() => setEditingInsights(true)}>
              <Edit3 className="h-4 w-4 mr-2" />
              Editar Insights & Scripts
            </Button>
          )}
           <Button variant="outline" onClick={handleExportCSV}>
             <FileSpreadsheet className="h-4 w-4 mr-2" />
             Exportar CSV
           </Button>
           <Button onClick={handlePrint}>
             <Printer className="h-4 w-4 mr-2" />
             Imprimir / Salvar PDF
           </Button>
         </div>
      </div>

      {/* Conteúdo do Relatório */}
      <div className="max-w-4xl mx-auto p-8 print:p-4 print:max-w-none">
        {/* Cabeçalho */}
        <div className="text-center mb-8 border-b pb-6">
          <h1 className="text-3xl font-bold text-foreground mb-2">
            📊 Relatório de Análise Comportamental
          </h1>
          <p className="text-xl text-muted-foreground">{contactName}</p>
          <p className="text-sm text-muted-foreground mt-2">
            Gerado em {format(new Date(), "dd 'de' MMMM 'de' yyyy 'às' HH:mm", { locale: ptBR })}
          </p>
        </div>

        {/* Dados do Contato */}
        <section className="mb-8">
          <h2 className="text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-4">
            👤 Dados do Contato
          </h2>
          <div className="grid grid-cols-2 gap-4 text-sm">
            <div><strong>Nome:</strong> {contactName}</div>
            <div><strong>WhatsApp:</strong> {contact.whatsapp || contact.phone || "Não informado"}</div>
            <div><strong>Email:</strong> {contact.email || "Não informado"}</div>
            <div><strong>Cargo:</strong> {contact.role_title || "Não informado"}</div>
            <div><strong>Canal Preferido:</strong> {behavior.preferredChannel || "Não informado"}</div>
            <div><strong>Score de Relacionamento:</strong> {contact.relationship_score != null ? `${contact.relationship_score}/100` : "Não informado"}</div>
          </div>
        </section>

        <InsightsHistorico
          insights={editedInsights}
          editing={editingInsights}
          onChange={(patch) => setEditedInsights(prev => prev ? { ...prev, ...patch } : null)}
        />

          {/* Neuromarketing Timeline & Evolução */}
          <section className="mb-8 print:break-before-page">
            <h2 className="text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-6 flex items-center gap-2">
              <Brain className="h-5 w-5 text-primary" /> Histórico Temporal de Neuromarketing & Empatia
            </h2>
            <NeuromarketingTimeline contactId={id!} />
          </section>

        <SecoesComportamentais
          disc={latestDisc}
          discProfileCadastro={behavior.discProfile}
          vak={data.vak}
          consentLogs={data.consentLogs}
        />

        <section className="mb-8 page-break-before">
          <h2 className="text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-6 flex items-center gap-2">
            <UserPlus className="h-5 w-5 text-primary" /> Modelo de Abordagem
          </h2>

          <div className="bg-primary/5 rounded-xl border border-primary/20 p-6 mb-6 space-y-2">
            <p className="text-[10px] font-bold text-muted-foreground uppercase tracking-widest flex items-center gap-2">
              <Target className="h-3 w-3 text-primary" /> Mensagem modelo (editável)
            </p>
            {editingInsights ? (
              <Textarea
                value={customScripts.main_script}
                onChange={(e) => setCustomScripts(prev => ({...prev, main_script: e.target.value}))}
                className="italic text-sm min-h-[100px]"
              />
            ) : (
              <div className="bg-card p-4 rounded-lg border border-border italic text-sm text-foreground leading-relaxed whitespace-pre-wrap">
                {customScripts.main_script}
              </div>
            )}
          </div>
        </section>

        <ReportHistorySection interactions={interactions} />

        {/* Rodapé */}
        <footer className="mt-12 pt-6 border-t text-center text-sm text-muted-foreground">
          <p>Relatório gerado automaticamente pelo Sistema de Inteligência Comportamental</p>
          <p className="mt-1">© {new Date().getFullYear()} - Todos os direitos reservados</p>
        </footer>
      </div>

      {/* Estilos de impressão */}
      <style>{`
        @media print {
          @page {
            margin: 1cm;
            size: A4;
          }
          body {
            -webkit-print-color-adjust: exact !important;
            print-color-adjust: exact !important;
          }
          .page-break-before {
            page-break-before: always;
          }
        }
      `}</style>
    </div>
  );
};

export default RelatorioContato;
