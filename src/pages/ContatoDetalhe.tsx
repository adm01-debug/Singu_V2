import { useEffect, useState, lazy, Suspense } from 'react';
import { CustomFieldsDisplay } from '@/components/custom-fields/CustomFieldsDisplay';
import { TrilhaAtividadesCard } from '@/components/atividades/TrilhaAtividadesCard';
import { DocumentsPanel } from '@/components/documents/DocumentsPanel';
import { CSATPanel } from '@/components/csat/CSATPanel';
import { VisitCheckinPanel } from '@/components/visits/VisitCheckinPanel';
import { Link, useParams } from 'react-router-dom';
import { AlertCircle, ArrowLeft, Video, LayoutGrid, FileText, BookOpen } from 'lucide-react';
import { DashboardErrorBoundary } from '@/components/dashboard/DashboardErrorBoundary';
import { IntentSignalCard } from '@/components/intent/IntentSignalCard';
import { CarnegieQuickAccess } from '@/components/carnegie/CarnegieQuickAccess';
import type { Contact as ContatoDominio } from '@/types';
import { BitrixSyncButton } from '@/components/bitrix/BitrixSyncButton';
import { SEOHead } from '@/components/seo/SEOHead';
import { formatContactName } from '@/lib/formatters';
import { PageHeader } from '@/components/navigation/PageHeader';
import { AppLayout } from '@/components/layout/AppLayout';
import { AIEmailComposerTrigger } from '@/components/ai/AIEmailComposerTrigger';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { FavoriteToggleButton } from '@/components/favorites/FavoriteToggleButton';
import { Skeleton } from '@/components/ui/skeleton';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { useContactDetail } from '@/hooks/useContactDetail';
import { useRecentlyViewed } from '@/hooks/useRecentlyViewed';
import { useLuxIntelligence } from '@/hooks/useLuxIntelligence';
import { useProactiveIntelligence } from '@/hooks/useProactiveIntelligence';
import { LuxButton } from '@/components/lux/LuxButton';
import { PlaybookSuggestionDrawer } from '@/components/playbooks/PlaybookSuggestionDrawer';
import { LuxIntelligencePanel } from '@/components/lux/LuxIntelligencePanel';
import { ProactiveIntelligencePanel } from '@/components/proactive-intelligence/ProactiveIntelligencePanel';
import { ContactTouchpointsTab } from '@/components/marketing/ContactTouchpointsTab';
import {
  ContactDetailHeader,
  ContactOverviewTab,
  ContactInteractionsTab,
  ContactBehavioralTab,
  ContactIntelligenceTab,
   ContactCommercialTab,
   ContactDataTab,
   LifeEventsTab,
   ContactTasksPanel,
   ContactNotesPanel,
   InteractionSummariesPanel,
   NeuroPnlSessionsPanel,
 } from '@/components/contact-detail';
 import { NeuromarketingTimeline } from '@/components/crm/behavior/NeuromarketingTimeline';
import { RelationshipTimeline } from '@/components/contact-detail/RelationshipTimeline';
import { MeetingMode } from '@/components/contact-detail/MeetingMode';
import { ValidateAllButton } from '@/components/enrichment/ValidateAllButton';
import { PeopleIntelTimeline } from '@/components/enrichment/PeopleIntelTimeline';
import { ContactEmailThreadsSection } from '@/components/contact-detail/ContactEmailThreadsSection';
import { ContactForm } from '@/components/forms/ContactForm';
import { ResponsiveDialog, ResponsiveDialogContent } from '@/components/ui/responsive-dialog';
import { useCompanies } from '@/hooks/useCompanies';
import type { Contact } from '@/hooks/useContacts';
import { BehavioralInsightsCard } from '@/components/contacts/BehavioralInsightsCard';
import { FeatureSpotlight } from '@/components/feedback/FeatureSpotlight';
   import { SentimentTrendChart } from '@/components/contact-detail/SentimentTrendChart';
   import { NextBestAction } from '@/components/crm/NextBestAction';
   import { SocialMediaIntelligenceCard } from '@/components/contact-detail/SocialMediaIntelligenceCard';
   import { SocialIntelligencePanel } from '@/components/contact-detail/SocialIntelligencePanel';
   import { OfferSuggestionsElite } from '@/components/crm/commercial/OfferSuggestionsElite';
   import { EscalationAutomation } from '@/components/crm/EscalationAutomation';

const ContactTimelineWidget = lazy(() => import('@/components/contact-detail/ContactTimelineWidget'));
const UnifiedCommunicationHistory = lazy(() => import('@/components/interactions/UnifiedCommunicationHistory'));

const ContactDetailSkeleton = () => (
  <AppLayout>
    <div className="min-h-screen p-4 md:p-6 space-y-4">
      <Skeleton className="h-5 w-56" />
      <div className="rounded-xl border p-6 space-y-4">
        <div className="flex gap-4">
          <Skeleton className="h-20 w-20 rounded-full" />
          <div className="flex-1 space-y-2">
            <Skeleton className="h-7 w-48" />
            <Skeleton className="h-4 w-72" />
            <div className="flex gap-2">
              <Skeleton className="h-6 w-20" />
              <Skeleton className="h-6 w-16" />
              <Skeleton className="h-6 w-24" />
            </div>
          </div>
        </div>
      </div>
      <Skeleton className="h-10 w-full max-w-md" />
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
        <Skeleton className="h-48" />
        <Skeleton className="h-48" />
        <Skeleton className="h-48" />
      </div>
    </div>
  </AppLayout>
);

const ContatoDetalhe = () => {
  const { id } = useParams();
  const { contact, company, interactions, insights, alerts, loading, error, refetch, updateContact } = useContactDetail(id);
  const { trackView } = useRecentlyViewed();
   const { 
     records: luxRecords, 
     latestRecord, 
     loading: luxLoading, 
     triggering, 
     triggerLux,
     createStakeholderContact
   } = useLuxIntelligence('contact', id);
  const proactiveIntelligence = useProactiveIntelligence(contact, interactions);
  const [meetingMode, setMeetingMode] = useState(false);
  const [playbooksOpen, setPlaybooksOpen] = useState(false);
  const [editOpen, setEditOpen] = useState(false);
  const [isSavingContact, setIsSavingContact] = useState(false);
  // A lista de empresas so e carregada quando o formulario abre.
  const { companies } = useCompanies({ enabled: editOpen });

  // A linha do banco devolve tags/interesses/hobbies nulos; o formulario tipa
  // esses campos como lista.
  const formContact = contact
    ? ({ ...contact, tags: contact.tags ?? [], interests: contact.interests ?? [], hobbies: contact.hobbies ?? [] } as Contact)
    : null;

  const handleUpdateContact = async (data: Record<string, unknown>) => {
    setIsSavingContact(true);
    const updated = await updateContact(data as Parameters<typeof updateContact>[0]);
    setIsSavingContact(false);
    if (!updated) return false;
    setEditOpen(false);
    return true;
  };

  useEffect(() => {
    if (contact && id) {
      trackView({
        id,
        type: 'contact',
        name: `${contact.first_name} ${contact.last_name}`.trim(),
        subtitle: contact.role_title || undefined,
        avatarUrl: contact.avatar_url || undefined,
      });
    }
  }, [contact, id, trackView]);

  const handleTriggerLux = () => {
    if (!contact) return;
    triggerLux({
      first_name: contact.first_name,
      last_name: contact.last_name,
      email: contact.email,
      phone: contact.phone,
      linkedin: contact.linkedin,
      instagram: contact.instagram,
      twitter: contact.twitter,
      company_name: company?.nome_crm,
    });
  };

  if (loading) return <ContactDetailSkeleton />;

  if (!contact) {
    return (
      <AppLayout>
        <div className="flex flex-col items-center justify-center min-h-[60vh] p-6 text-center">
          <AlertCircle className="w-12 h-12 text-muted-foreground mb-4" />
          <p className="text-muted-foreground mb-4">{error || 'Contato não encontrado'}</p>
          {error && <Button variant="outline" onClick={() => refetch()}>Tentar novamente</Button>}
          <Link to="/contatos">
            <Button variant="link">
              <ArrowLeft className="mr-1.5 h-4 w-4" />
              Voltar para contatos
            </Button>
          </Link>
        </div>
      </AppLayout>
    );
  }

  const isProcessing = latestRecord?.status === 'processing';

  return (
    <>
    <AppLayout>
      <SEOHead title={formatContactName(contact.first_name, contact.last_name)} description={`Detalhes do contato ${formatContactName(contact.first_name, contact.last_name)}`} />
      <div className="min-h-screen p-4 md:p-6 space-y-4">
        {error && (
          <div role="alert" className="p-3 rounded-lg border border-destructive/30 text-destructive flex items-center justify-between gap-2">
            <span>Não foi possível atualizar a ficha. Exibindo os dados da última consulta concluída.</span>
            <Button variant="outline" size="sm" onClick={() => refetch()}>Tentar novamente</Button>
          </div>
        )}
        {/* Breadcrumb + Lux */}
        <PageHeader
          backFallback="/contatos"
          title={formatContactName(contact.first_name, contact.last_name)}
          actions={
            <div className="flex items-center gap-2">
              <FavoriteToggleButton
                entityType="contact"
                entityId={contact.id}
                entityLabel={formatContactName(contact.first_name, contact.last_name)}
                compact
              />
              <Button asChild variant="outline" size="sm" className="gap-1.5">
                <Link to={`/contatos/${contact.id}/ficha-360`}>
                  <LayoutGrid className="h-4 w-4" />
                  Ficha 360
                </Link>
              </Button>
              <AIEmailComposerTrigger variant="pill" prefilledContactId={contact.id} label="Email com IA" />
              <ValidateAllButton
                contactId={contact.id}
                fallbackEmail={contact.email}
                fallbackPhone={contact.phone}
              />
              <Button asChild variant="outline" size="sm" className="gap-1.5">
                <Link to={`/relatorio/${contact.id}`}>
                  <FileText className="h-4 w-4" />
                  Relatório Completo
                </Link>
              </Button>
              <Button
                variant="outline"
                size="sm"
                className="gap-1.5"
                onClick={() => setPlaybooksOpen(true)}
              >
                <BookOpen className="h-4 w-4" />
                Playbooks
              </Button>
              <LuxButton
                onClick={handleTriggerLux}
                loading={triggering}
                processing={isProcessing}
                variant="header"
              />
              {/* MKT-045: saida para o Bitrix. Um registro por clique. */}
              <BitrixSyncButton entity="contact" id={contact.id} bitrixId={contact.bitrix_contact_id} />
            </div>
          }
        />

        {/* Header Card */}
        <ContactDetailHeader
          contact={contact}
          company={company}
          interactionCount={interactions.length}
          onEdit={() => setEditOpen(true)}
        />

        <ResponsiveDialog open={editOpen} onOpenChange={setEditOpen}>
          <ResponsiveDialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
            <ContactForm
              contact={formContact}
              companies={companies}
              onSubmit={handleUpdateContact}
              onCancel={() => setEditOpen(false)}
              isSubmitting={isSavingContact}
            />
          </ResponsiveDialogContent>
        </ResponsiveDialog>

        {playbooksOpen && (
          <PlaybookSuggestionDrawer
            open
            onOpenChange={setPlaybooksOpen}
            context={{
              contact_id: contact.id,
              industry: company?.industry ?? undefined,
              persona: contact.role ?? undefined,
            }}
          />
        )}

        {/* Meeting Mode Button */}
        <div className="flex justify-end">
          <FeatureSpotlight
            featureId="contact-meeting-mode"
            title="Modo Reunião"
            description="Gravado e transcrito aqui: o Copilot acompanha a conversa em tempo real e sugere respostas."
          >
            <Button
              variant="outline"
              size="sm"
              onClick={() => setMeetingMode(true)}
              className="gap-2"
            >
              <Video className="w-4 h-4" />
              Modo Reunião
            </Button>
          </FeatureSpotlight>
        </div>

        {/* Proactive Intelligence Panel */}
        <ProactiveIntelligencePanel
          data={proactiveIntelligence}
          contactName={formatContactName(contact.first_name, contact.last_name)}
        />

        {/* Tab Navigation */}
        <Tabs defaultValue="resumo" className="space-y-4">
          <TabsList className="w-full overflow-x-auto scrollbar-hide flex h-auto gap-1 bg-muted/50 p-1 md:flex-wrap">
            <TabsTrigger value="resumo" className="text-xs sm:text-sm">Resumo</TabsTrigger>
            <TabsTrigger value="dados" className="text-xs sm:text-sm">Dados</TabsTrigger>
            <TabsTrigger value="interacoes" className="text-xs sm:text-sm">
              Atividades
            </TabsTrigger>
            <TabsTrigger value="comportamental" className="text-xs sm:text-sm">Comportamental</TabsTrigger>
            <TabsTrigger value="inteligencia" className="text-xs sm:text-sm">Inteligência</TabsTrigger>
            <TabsTrigger value="comercial" className="text-xs sm:text-sm">Comercial</TabsTrigger>
            <TabsTrigger value="tarefas" className="text-xs sm:text-sm">Tarefas</TabsTrigger>
            <TabsTrigger value="notas" className="text-xs sm:text-sm">Notas</TabsTrigger>
            <TabsTrigger value="lux" className="text-xs sm:text-sm">Lux Intelligence</TabsTrigger>
            <TabsTrigger value="touchpoints" className="text-xs sm:text-sm">Touchpoints</TabsTrigger>
            <TabsTrigger value="life-events" className="text-xs sm:text-sm">Marcos de Vida</TabsTrigger>
          </TabsList>

          <TabsContent value="resumo">
            <DashboardErrorBoundary sectionName="Resumo">
              <div className="space-y-4">
                  <div className="grid grid-cols-1 xl:grid-cols-3 gap-4">
                    <div className="xl:col-span-2">
                      <NextBestAction contactId={contact.id} />
                    </div>
                    <div className="xl:col-span-1">
                      <EscalationAutomation contactId={contact.id} />
                    </div>
                  </div>
                <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
                  <ContactOverviewTab
                    contact={contact}
                    company={company}
                    insights={insights}
                    alerts={alerts}
                    interactionCount={interactions.length}
                  />
                  <SocialMediaIntelligenceCard 
                    contactId={contact.id} 
                    linkedin={contact.linkedin ?? ''}
                    instagram={contact.instagram ?? ''}
                    twitter={contact.twitter ?? ''}
                  />
                </div>
                 <RelationshipTimeline
                   interactions={interactions}
                   contact={contact as unknown as { relationship_score?: number | null; relationship_stage?: string | null; created_at: string }}
                 />
                <BehavioralInsightsCard contactId={contact.id} />
                <Suspense fallback={<Skeleton className="h-48 rounded-lg" />}>
                  <ContactTimelineWidget contactId={contact.id} />
                </Suspense>
              </div>
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="dados">
            <DashboardErrorBoundary sectionName="Dados">
              <div className="space-y-4">
                <ContactDataTab contact={contact} />
                <PeopleIntelTimeline contactId={contact.id} />
                <CustomFieldsDisplay entityType="contact" entityId={contact.id} />
                <DocumentsPanel entityType="contact" entityId={contact.id} />
                <DashboardErrorBoundary sectionName="Trilha do cadastro">
                  <TrilhaAtividadesCard escopo={{ tipo: 'cadastro', entidade: 'contact', entidadeId: contact.id }} />
                </DashboardErrorBoundary>
              </div>
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="interacoes">
            <DashboardErrorBoundary sectionName="Atividades">
              <SentimentTrendChart contactId={contact.id} />
              <ContactEmailThreadsSection contactId={contact.id} />
              <ContactInteractionsTab
                interactions={interactions}
                contact={contact}
                companyId={contact.company_id}
                onInteractionAdded={refetch}
              />
              <Suspense fallback={<Skeleton className="h-40 rounded-lg mt-4" />}>
                <div className="mt-4">
                  <UnifiedCommunicationHistory contactId={contact.id} />
                </div>
              </Suspense>
            </DashboardErrorBoundary>
          </TabsContent>

           <TabsContent value="comportamental" className="space-y-4">
             <DashboardErrorBoundary sectionName="Comportamental">
               <NeuromarketingTimeline contactId={contact.id} />
               <ContactBehavioralTab contact={contact} interactions={interactions} />
               <NeuroPnlSessionsPanel contactId={contact.id} companyId={contact.company_id} />
             </DashboardErrorBoundary>
             <DashboardErrorBoundary sectionName="Princípios de Carnegie">
               {/* O painel so le contact.behavior (via lib/contact-utils), que a linha do banco tem. */}
               <CarnegieQuickAccess contact={contact as unknown as ContatoDominio} />
             </DashboardErrorBoundary>
           </TabsContent>

          <TabsContent value="inteligencia">
            {/* CORE-053: o IntentSignalCard existia e so era usado em
                EmpresaDetalhe.tsx:301 (scope "account"); o contato ficou sem o
                card de intencao. Boundary proprio para que falha nele nao
                derrube o resto da aba. */}
            <DashboardErrorBoundary sectionName="Sinais de Intenção">
              <IntentSignalCard scope="contact" scopeId={contact.id} title="Sinais de Intenção" />
            </DashboardErrorBoundary>
            <DashboardErrorBoundary sectionName="Inteligência">
               <ContactIntelligenceTab
                 contactId={contact.id}
                 contactName={formatContactName(contact.first_name, contact.last_name)}
                 linkedinUrl={contact.linkedin}
                 websiteUrl={company?.website}
                 currentScore={contact.relationship_score || 0}
                 currentSentiment={contact.sentiment || 'neutral'}
                 interactions={interactions}
               />

                                <SocialIntelligencePanel contactId={contact.id} />

            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="comercial">
            <DashboardErrorBoundary sectionName="Comercial">
              <div className="space-y-4">
                <ContactCommercialTab contactId={contact.id} companyId={contact.company_id ?? undefined} />
                <OfferSuggestionsElite contactId={contact.id} />
                <CSATPanel contactId={contact.id} />
                <VisitCheckinPanel contactId={contact.id} entityType="contact" />
              </div>
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="tarefas">
            <DashboardErrorBoundary sectionName="Tarefas">
              <ContactTasksPanel contactId={contact.id} />
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="notas" className="space-y-4">
            <DashboardErrorBoundary sectionName="Notas">
              <ContactNotesPanel contactId={contact.id} />
              <InteractionSummariesPanel contactId={contact.id} companyId={contact.company_id} />
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="lux">
            <DashboardErrorBoundary sectionName="Lux Intelligence">
              <Card>
                <CardContent className="pt-6">
                   <LuxIntelligencePanel
                     record={latestRecord}
                     records={luxRecords}
                     entityType="contact"
                     loading={luxLoading}
                     onTrigger={handleTriggerLux}
                     triggering={triggering}
                     onAddContact={async (s) => {
                       await createStakeholderContact(s);
                     }}
                   />
                </CardContent>
              </Card>
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="touchpoints">
            <DashboardErrorBoundary sectionName="Touchpoints">
              <ContactTouchpointsTab contactId={contact.id} />
            </DashboardErrorBoundary>
          </TabsContent>

          <TabsContent value="life-events">
            <DashboardErrorBoundary sectionName="Marcos de Vida">
              <LifeEventsTab contactId={contact.id} />
            </DashboardErrorBoundary>
          </TabsContent>
        </Tabs>
      </div>
    </AppLayout>

    {/* Meeting Mode Overlay */}
    <MeetingMode
      contact={contact}
      interactions={interactions}
      open={meetingMode}
      onClose={() => setMeetingMode(false)}
    />
    </>
  );
};

export default ContatoDetalhe;
