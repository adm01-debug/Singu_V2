import { useState, useEffect, useCallback, useMemo, useRef } from 'react';
import { CustomFieldsDisplay } from '@/components/custom-fields/CustomFieldsDisplay';
import { DocumentsPanel } from '@/components/documents/DocumentsPanel';
import { useParams, Link } from 'react-router-dom';
import { DashboardErrorBoundary } from '@/components/dashboard/DashboardErrorBoundary';
import { SEOHead } from '@/components/seo/SEOHead';
import { PageHeader } from '@/components/navigation/PageHeader';
import { BitrixSyncButton } from '@/components/bitrix/BitrixSyncButton';
import { queryExternalData, insertExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { toTitleCase } from '@/lib/formatters';
import { useRecentlyViewed } from '@/hooks/useRecentlyViewed';
import { useLuxIntelligence } from '@/hooks/useLuxIntelligence';
import { useCompanyPhones, useCompanyEmails, useCompanyAddresses, useCompanySocialMedia, useCompanyCnaes, useCompanyRfmScores, useCompanyStakeholders } from '@/hooks/useCompanyRelatedData';
import { useCompanySummaryView } from '@/hooks/useCompanyViews';
import { mapCompany, useCompanies, type Company } from '@/hooks/useCompanies';
import { motion } from 'framer-motion';
import {
  Building2, Users, Edit, Plus, MessageSquare,
  Network, BarChart3, Sparkles, Database, ShoppingCart,
  AlertTriangle, RotateCcw, Target, PieChart, KeyRound, Zap, Truck
} from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { EntityDetailPageSkeleton } from '@/components/skeletons/PageSkeletons';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { FavoriteToggleButton } from '@/components/favorites/FavoriteToggleButton';
import { Dialog, DialogContent } from '@/components/ui/dialog';
import { CompanyForm } from '@/components/forms/CompanyForm';
import { ContactForm } from '@/components/forms/ContactForm';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { TrilhaAtividadesCard } from '@/components/atividades/TrilhaAtividadesCard';
import { CompanyHealthScore } from '@/components/ui/company-health-score';
import { StakeholderMap } from '@/components/stakeholders/StakeholderMap';
import { LuxButton } from '@/components/lux/LuxButton';
import { LuxIntelligencePanel } from '@/components/lux/LuxIntelligencePanel';
import { CompanyProfileCard } from '@/components/company-detail/CompanyProfileCard';
import { PainelCarteiraEmpresa } from '@/components/carteira/PainelCarteiraEmpresa';
import { CompanyInsightsTab } from '@/components/company-detail/CompanyInsightsTab';
import { IntentSignalCard } from '@/components/intent/IntentSignalCard';
import { CompanyInteractionsTab } from '@/components/company-detail/CompanyInteractionsTab';
import { useInteractions } from '@/hooks/useInteractions';
import { CompanyDataTab } from '@/components/company-detail/CompanyDataTab';
import { CompanyCommercialTab } from '@/components/company-detail/CompanyCommercialTab';
import { CompanyEnrichedCard } from '@/components/company-detail/CompanyEnrichedCard';
import { CompanyDuplicatesPanel } from '@/components/company-detail/CompanyDuplicatesPanel';
import { CompanyErpProposalsWidget } from '@/components/erp/CompanyErpProposalsWidget';
 import { ContactsTabContent } from './empresa-detalhe/ContactsTabContent';
 import { RelatedContactsSection } from '@/components/company-detail/contacts/RelatedContactsSection';
 import { UnifiedTimelineSection } from '@/components/company-detail/timeline/UnifiedTimelineSection';
 import { QuickFollowUpGenerator } from '@/components/company-detail/QuickFollowUpGenerator';
import { normalizeExternalContact, prepareContactWrite, type Contact } from '@/hooks/useContacts';
import { useAuth } from '@/hooks/useAuth';
import type { Tables } from '@/integrations/supabase/types';
import { logger } from "@/lib/logger";
import { useToast } from '@/hooks/use-toast';
import { parseApiError } from '@/lib/errorMessages';
import { CompanyExecutiveSummary } from '@/components/company-detail/CompanyExecutiveSummary';
import { SupplierPixKeysCard } from '@/components/company-detail/pix/SupplierPixKeysCard';
import { ComprasFornecedorCard } from '@/components/company-detail/ComprasFornecedorCard';
import { CarrierPracasCard } from '@/components/company-detail/pracas/CarrierPracasCard';
import { CooperativaIndicadoresCard } from '@/components/company-detail/cooperativa/CooperativaIndicadoresCard';
import { CompanyQuickActionsPanel } from '@/components/company-detail/CompanyQuickActionsPanel';
import { RegimeTributarioCard } from '@/components/company-detail/regime/RegimeTributarioCard';

type Interaction = Tables<'interactions'>;
type HealthStatus = 'growing' | 'stable' | 'cutting' | 'unknown';

const EmpresaDetalhe = () => {
  const { id } = useParams();
  const { user } = useAuth();
  const owner = user?.id ?? null;
  const { toast } = useToast();
  const { trackView } = useRecentlyViewed();
   const { 
     records: luxRecords, 
     latestRecord: luxRecord, 
     loading: luxLoading, 
     triggering: luxTriggering, 
     triggerLux,
     createStakeholderContact
   } = useLuxIntelligence('company', id);
  const { interactions: hookInteractions } = useInteractions(undefined, id);
  const [company, setCompany] = useState<Company | null>(null);
  const [companyOwner, setCompanyOwner] = useState<string | null>(null);
  const [contacts, setContacts] = useState<Contact[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<'company' | 'contacts' | null>(null);
  const requestRef = useRef<AbortController | null>(null);
  const [isEditOpen, setIsEditOpen] = useState(false);
  const [isAddContactOpen, setIsAddContactOpen] = useState(false);
  const [editSubmitting, setEditSubmitting] = useState(false);
  const { updateCompany } = useCompanies({ enabled: false });

  const phonesHook = useCompanyPhones(id);
  const emailsHook = useCompanyEmails(id);
  const addressesHook = useCompanyAddresses(id);
  const socialMediaHook = useCompanySocialMedia(id);
  const cnaesHook = useCompanyCnaes(id);
  const rfmHook = useCompanyRfmScores(id);
  const stakeholdersHook = useCompanyStakeholders(id);
  const { data: companySummary } = useCompanySummaryView(id);

  const isDeleted = !!company?.deleted_at;
  const leadScore = companySummary?.lead_score ?? company?.lead_score;
  const leadStatus = companySummary?.lead_status ?? company?.lead_status;

  const handleRestore = async () => {
    if (!id) return;
    try {
      // restore_company é a RPC que também devolve contatos e clientes levados
      // pela exclusão; atualizar só a linha deixaria filhos órfãos excluídos.
      const { data: rpc, error } = await supabase.rpc('restore_company', { p_company_id: id });
      if (error) throw error;
      if ((rpc as { success?: boolean } | null)?.success !== true) {
        throw new Error('A empresa não foi reativada. Verifique a lista de empresas.');
      }
      toast({ title: 'Empresa restaurada', description: 'A empresa foi reativada com sucesso.' });
      fetchCompanyData();
    } catch (e) {
      toast({ title: 'Erro ao restaurar', description: parseApiError(e, 'Tente novamente'), variant: 'destructive' });
    }
  };

  const fetchCompanyData = useCallback(async () => {
    requestRef.current?.abort();
    const controller = new AbortController();
    requestRef.current = controller;
    setLoading(true);
    setLoadError(null);
    let stage: 'company' | 'contacts' = 'company';
    try {
      const { data: companyResult, error: companyError } = await queryExternalData<unknown>({
        table: 'companies',
        select: '*,company_addresses(id,is_primary,logradouro,numero,cidade,estado,latitude,longitude),company_emails(id,is_primary,email),company_phones(id,is_primary,numero)',
        filters: [{ type: 'eq', column: 'id', value: id }],
        signal: controller.signal,
      });
      if (controller.signal.aborted) return;
      if (companyError) throw companyError;
      const companyData = companyResult?.[0] ? mapCompany(companyResult[0]) : null;
      setCompany(companyData);
      setCompanyOwner(owner);

      if (companyData && id) {
        trackView({ id, type: 'company', name: companyData.name, subtitle: companyData.industry || undefined, avatarUrl: companyData.logo_url || undefined });
      }

      if (companyData) {
        stage = 'contacts';
        const { data: contactsResult, error: contactsError } = await queryExternalData<unknown>({ table: 'contacts', filters: [{ type: 'eq', column: 'company_id', value: id }], order: { column: 'relationship_score', ascending: false }, signal: controller.signal });
        if (controller.signal.aborted) return;
        if (contactsError) throw contactsError;
        const normalizedContacts = (contactsResult || []).map(normalizeExternalContact);
        setContacts(normalizedContacts);

        // As interações agora são gerenciadas pelo hook useInteractions(undefined, id)
        // Isso remove o fetch manual e garante resiliência e cache via React Query.
      }
    } catch (error) {
      if (controller.signal.aborted) return;
      setLoadError(stage);
      logger.error('Error fetching company data:', error);
      toast({ title: 'Erro ao carregar empresa', description: parseApiError(error, 'Tente novamente'), variant: 'destructive' });
    } finally {
      if (!controller.signal.aborted) setLoading(false);
    }
  }, [id, owner, trackView, toast]);

  useEffect(() => {
    setCompany(null);
    setCompanyOwner(null);
    setContacts([]);
    if (id && owner) fetchCompanyData();
    return () => requestRef.current?.abort();
  }, [id, owner, fetchCompanyData]);

  const stats = useMemo(() => {
    const avgScore = contacts.length > 0 ? Math.round(contacts.reduce((sum, c) => sum + (c.relationship_score || 0), 0) / contacts.length) : 0;
    const total = hookInteractions.length;
    const positive = hookInteractions.filter(i => i.sentiment === 'positive').length;
    const pending = hookInteractions.filter(i => i.follow_up_required && !i.follow_up_date).length;
    const lastDate = total > 0 ? new Date(hookInteractions[0]?.created_at || Date.now()) : null;
    const daysSince = lastDate ? Math.floor((Date.now() - lastDate.getTime()) / (1000 * 60 * 60 * 24)) : undefined;
    return { avgScore, total, positive, positiveRatio: total > 0 ? positive / total : 0, pending, daysSince };
  }, [contacts, hookInteractions]);

  const handleEditSubmit = async (data: Record<string, unknown>) => {
    if (!id) return false;
    setEditSubmitting(true);
    try {
      const updated = await updateCompany(id, data, company?.version);
      if (!updated) return false;
      setIsEditOpen(false);
      fetchCompanyData();
      return true;
    } catch (error) {
      logger.error('Error updating company:', error);
      toast({ title: 'Erro ao atualizar', description: 'Verifique os dados e tente novamente.', variant: 'destructive' });
      return false;
    } finally { setEditSubmitting(false); }
  };

  if ((loading && !company) || (company && (company.id !== id || companyOwner !== owner))) return (<AppLayout><EntityDetailPageSkeleton /></AppLayout>);
  if (!company) { return (<AppLayout><div className="p-6 text-center" role={loadError ? 'alert' : undefined}>{loadError ? <AlertTriangle className="w-16 h-16 text-destructive mx-auto mb-4" /> : <Building2 className="w-16 h-16 text-muted-foreground mx-auto mb-4" />}<h2 className="text-xl font-semibold mb-2">{loadError ? 'Não foi possível carregar a empresa' : 'Empresa não encontrada'}</h2><p className="text-muted-foreground mb-4">{loadError ? 'Confira sua conexão e tente novamente.' : 'A empresa que você procura não existe ou foi removida.'}</p>{loadError && <Button onClick={fetchCompanyData} className="mr-2">Tentar novamente</Button>}<Link to="/empresas"><Button variant={loadError ? 'outline' : 'default'}>Voltar para Empresas</Button></Link></div></AppLayout>); }

   const healthStatus = (company.financial_health as HealthStatus) || 'unknown';
   const companyName = company.name || 'Empresa';

  return (
    <>
    <AppLayout>
      <SEOHead title={toTitleCase(company.name)} description={`Detalhes da empresa ${toTitleCase(company.name)}`} />
      <div className="min-h-screen pt-2 md:pt-4">
        <div className="px-4 md:px-6 pt-3 md:pt-4">
          <PageHeader
            backFallback="/empresas"
            title={toTitleCase(company.name)}
            actions={
              /* MKT-045: saida para o Bitrix. Um registro por clique. */
              <BitrixSyncButton entity="company" id={company.id} bitrixId={company.bitrix_company_id} />
            }
          />
        </div>
        <div className="px-4 md:px-6 mt-2"><PainelCarteiraEmpresa companyId={company.id} /></div>

        {loading && <div role="status" className="mx-4 md:mx-6 mt-2 text-sm text-muted-foreground">Atualizando dados da empresa…</div>}
        {loadError && (
          <div role="alert" className="mx-4 md:mx-6 mt-2 p-3 rounded-lg border border-destructive/30 text-destructive flex items-center justify-between gap-2">
            <span>{loadError === 'contacts' ? 'Não foi possível carregar os contatos desta empresa.' : 'Não foi possível atualizar os dados desta empresa.'}</span>
            <Button variant="outline" size="sm" onClick={fetchCompanyData}>Tentar novamente</Button>
          </div>
        )}

        {isDeleted && (
          <div className="mx-4 md:mx-6 mt-2 mb-2 px-4 py-3 bg-destructive/10 border border-destructive/30 rounded-xl flex items-center justify-between gap-3">
            <div className="flex items-center gap-2 text-destructive">
              <AlertTriangle className="w-5 h-5 shrink-0" />
              <div><p className="text-sm font-medium">Empresa excluída</p><p className="text-xs opacity-80">Esta empresa foi removida e não aparece na listagem.</p></div>
            </div>
            <Button size="sm" variant="outline" className="border-destructive/40 text-destructive hover:bg-destructive/10" onClick={handleRestore}><RotateCcw className="w-4 h-4 mr-1.5" />Restaurar</Button>
          </div>
        )}

        <div className="h-56 bg-gradient-primary relative z-0 overflow-hidden rounded-2xl mx-4 md:mx-6 mt-2">
          {(leadScore || leadStatus) && (
            <div className="absolute top-4 left-4 z-10">
              <div className="flex items-center gap-2 bg-primary-foreground/15 backdrop-blur-sm rounded-lg px-3 py-1.5">
                <Target className="w-4 h-4 text-primary-foreground/80" />
                <span className="text-xs font-medium text-primary-foreground">Lead{leadScore ? ` ${leadScore}/100` : ''}{leadStatus ? ` · ${leadStatus}` : ''}</span>
              </div>
            </div>
          )}
          <div className="absolute top-4 right-4 flex items-center gap-2">
            <LuxButton onClick={() => triggerLux({ name: company.name, cnpj: company.cnpj, website: company.website, industry: company.industry })} loading={luxTriggering} processing={luxRecord?.status === 'processing'} variant="header" />
            <Link to={`/empresas/${id}/analytics`}>
              <Button className="bg-primary-foreground/10 backdrop-blur hover:bg-primary-foreground/20 text-primary-foreground border-0"><PieChart className="w-4 h-4 mr-2" />Analytics do Perfil</Button>
            </Link>
            <Button className="bg-primary-foreground/10 backdrop-blur hover:bg-primary-foreground/20 text-primary-foreground border-0" onClick={() => setIsAddContactOpen(true)}><Plus className="w-4 h-4 mr-2" />Novo Contato</Button>
            <FavoriteToggleButton
              entityType="company"
              entityId={id!}
              entityLabel={company.name}
              className="bg-primary-foreground/10 backdrop-blur hover:bg-primary-foreground/20 text-primary-foreground border-0"
            />
            <Button className="bg-primary-foreground/10 backdrop-blur hover:bg-primary-foreground/20 text-primary-foreground border-0" onClick={() => setIsEditOpen(true)}><Edit className="w-4 h-4 mr-2" />Editar</Button>
          </div>
        </div>

        <div className="relative z-10 px-4 md:px-6 -mt-12 md:-mt-16 pb-6">
          <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
             <div className="space-y-4">
               <CompanyProfileCard 
                 company={company} 
                 contactCount={contacts.length} 
                 totalInteractions={stats.total} 
                 avgRelationshipScore={stats.avgScore} 
                 phones={phonesHook.data} 
                 emails={emailsHook.data} 
                 addresses={addressesHook.data} 
                 socialMedia={socialMediaHook.data} 
               />
               
               <DashboardErrorBoundary sectionName="Pessoas Relacionadas">
                 <RelatedContactsSection contacts={contacts} companyId={id!} />
               </DashboardErrorBoundary>
 
               <DashboardErrorBoundary sectionName="Próximos Passos IA">
                 <QuickFollowUpGenerator companyId={id!} companyName={companyName} />
               </DashboardErrorBoundary>
 
               <DashboardErrorBoundary sectionName="Resumo Executivo">
                 <CompanyExecutiveSummary 
                   companyId={id!} 
                   data={{
                     healthScore: companySummary?.health_score,
                     rfmSegment: companySummary?.rfm_segment,
                     leadScore: companySummary?.lead_score,
                     leadStatus: companySummary?.lead_status,
                     growthPropensity: 72 
                   }}
                 />
               </DashboardErrorBoundary>
             </div>

             <div className="lg:col-span-2 space-y-4">
               <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                 <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.1 }}>
                   <CompanyHealthScore financialHealth={healthStatus} contactCount={contacts.length} avgRelationshipScore={stats.avgScore} totalInteractions={stats.total} positiveInteractionsRatio={stats.positiveRatio} pendingFollowUps={stats.pending} daysSinceLastInteraction={stats.daysSince} />
                 </motion.div>
                 
                 <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.15 }}>
                   <UnifiedTimelineSection companyId={id!} />
                 </motion.div>
               </div>

              <Tabs defaultValue="contacts" className="w-full">
                <TabsList className="flex w-full overflow-x-auto gap-1">
                  <TabsTrigger value="contacts" className="flex items-center gap-2"><Users className="w-4 h-4" /><span className="hidden sm:inline">Contatos ({contacts.length})</span><span className="sm:hidden">{contacts.length}</span></TabsTrigger>
                  <TabsTrigger value="data" className="flex items-center gap-2"><Database className="w-4 h-4" /><span className="hidden sm:inline">Dados</span></TabsTrigger>
                  <TabsTrigger value="stakeholders" className="flex items-center gap-2"><Network className="w-4 h-4" /><span className="hidden sm:inline">Stakeholders</span></TabsTrigger>
                  <TabsTrigger value="interactions" className="flex items-center gap-2"><MessageSquare className="w-4 h-4" /><span className="hidden sm:inline">Histórico ({stats.total})</span><span className="sm:hidden">{stats.total}</span></TabsTrigger>
                  <TabsTrigger value="commercial" className="flex items-center gap-2"><ShoppingCart className="w-4 h-4" /><span className="hidden sm:inline">Comercial</span></TabsTrigger>
                  <TabsTrigger value="insights" className="flex items-center gap-2"><BarChart3 className="w-4 h-4" /><span className="hidden sm:inline">Insights</span></TabsTrigger>
                  <TabsTrigger value="acoes" className="flex items-center gap-2"><Zap className="w-4 h-4" /><span className="hidden sm:inline">Ações</span></TabsTrigger>
                  <TabsTrigger value="lux" className="flex items-center gap-2 text-accent-foreground"><Sparkles className="w-4 h-4" /><span className="hidden sm:inline">Lux</span></TabsTrigger>
                  {company.is_supplier && <TabsTrigger value="compras-fornecedor" className="flex items-center gap-2"><Truck className="w-4 h-4" /><span className="hidden sm:inline">Compras</span></TabsTrigger>}
                  {company.is_supplier && <TabsTrigger value="pix" className="flex items-center gap-2"><KeyRound className="w-4 h-4" /><span className="hidden sm:inline">Chave PIX</span></TabsTrigger>}
                </TabsList>

                <TabsContent value="contacts" className="mt-4"><DashboardErrorBoundary sectionName="Contatos"><ContactsTabContent contacts={contacts} /></DashboardErrorBoundary></TabsContent>
                <TabsContent value="data" className="mt-4 space-y-4"><DashboardErrorBoundary sectionName="Dados"><CompanyDataTab cnaes={cnaesHook.data} rfmScores={rfmHook.data} stakeholders={stakeholdersHook.data} loading={cnaesHook.isLoading || rfmHook.isLoading || stakeholdersHook.isLoading} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Campos Personalizados"><CustomFieldsDisplay entityType="company" entityId={id!} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Documentos"><DocumentsPanel entityType="company" entityId={id!} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Dados Enriquecidos"><CompanyEnrichedCard companyId={id!} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Regime Tributário"><RegimeTributarioCard companyId={id!} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Praças de Atendimento"><CarrierPracasCard companyId={id!} /></DashboardErrorBoundary>{company.tipo_cooperativa && <DashboardErrorBoundary sectionName="Bureau BCB"><CooperativaIndicadoresCard companyId={id!} tipoCooperativa={company.tipo_cooperativa} /></DashboardErrorBoundary>}<DashboardErrorBoundary sectionName="Duplicatas"><CompanyDuplicatesPanel /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Trilha do cadastro"><TrilhaAtividadesCard escopo={{ tipo: 'cadastro', entidade: 'company', entidadeId: id! }} /></DashboardErrorBoundary></TabsContent>
                <TabsContent value="stakeholders" className="mt-4"><DashboardErrorBoundary sectionName="Stakeholders"><motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}><StakeholderMap contacts={contacts} interactions={hookInteractions} companyId={id} /></motion.div></DashboardErrorBoundary></TabsContent>
                <TabsContent value="interactions" className="mt-4"><DashboardErrorBoundary sectionName="Interações"><CompanyInteractionsTab interactions={hookInteractions} contacts={contacts} companyId={id!} companyName={company?.nome_crm} /></DashboardErrorBoundary></TabsContent>
                <TabsContent value="commercial" className="mt-4 space-y-4"><DashboardErrorBoundary sectionName="Comercial"><CompanyCommercialTab companyId={id!} /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Propostas ERP"><CompanyErpProposalsWidget companyId={id!} /></DashboardErrorBoundary></TabsContent>
                <TabsContent value="insights" className="mt-4 space-y-4"><DashboardErrorBoundary sectionName="Sinais de Intenção"><IntentSignalCard scope="account" scopeId={id} title="Sinais de Intenção" /></DashboardErrorBoundary><DashboardErrorBoundary sectionName="Insights"><CompanyInsightsTab companyId={company.id} contacts={contacts} avgRelationshipScore={stats.avgScore} totalInteractions={stats.total} positiveInteractions={stats.positive} pendingFollowUps={stats.pending} /></DashboardErrorBoundary></TabsContent>
                {company.is_supplier && <TabsContent value="compras-fornecedor" className="mt-4"><DashboardErrorBoundary sectionName="Compras com o fornecedor"><ComprasFornecedorCard companyId={company.id} /></DashboardErrorBoundary></TabsContent>}
                {company.is_supplier && <TabsContent value="pix" className="mt-4"><DashboardErrorBoundary sectionName="Chave PIX"><SupplierPixKeysCard companyId={company.id} cnpjFornecedor={company.cnpj ?? ''} /></DashboardErrorBoundary></TabsContent>}
                <TabsContent value="acoes" className="mt-4"><DashboardErrorBoundary sectionName="Ações rápidas"><CompanyQuickActionsPanel companyId={company.id} /></DashboardErrorBoundary></TabsContent>
                 <TabsContent value="lux" className="mt-4">
                   <DashboardErrorBoundary sectionName="Lux Intelligence">
                     <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}>
                       <Card>
                         <CardContent className="pt-6">
                           <LuxIntelligencePanel 
                             record={luxRecord} 
                             records={luxRecords} 
                             entityType="company" 
                             loading={luxLoading} 
                             onTrigger={() => triggerLux({ name: company.name, cnpj: company.cnpj, website: company.website, industry: company.industry })} 
                             triggering={luxTriggering}
                             onAddContact={async (s) => {
                               await createStakeholderContact(s);
                             }}
                           />
                         </CardContent>
                       </Card>
                     </motion.div>
                   </DashboardErrorBoundary>
                 </TabsContent>
              </Tabs>

              {company.notes && (
                <motion.div initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, delay: 0.2 }}>
                  <Card><CardContent className="pt-6"><div className="flex items-center gap-2 mb-3"><Edit className="w-4 h-4 text-muted-foreground" /><h3 className="text-sm font-semibold">Notas</h3></div><p className="text-sm text-muted-foreground whitespace-pre-wrap">{company.notes}</p></CardContent></Card>
                </motion.div>
              )}
            </div>
          </div>
        </div>
      </div>
    </AppLayout>

    <Dialog open={isEditOpen} onOpenChange={setIsEditOpen}>
      <DialogContent className="max-w-5xl max-h-[90vh] overflow-hidden">
        <CompanyForm company={company} onSubmit={handleEditSubmit} onCancel={() => setIsEditOpen(false)} isSubmitting={editSubmitting} />
      </DialogContent>
    </Dialog>

    <Dialog open={isAddContactOpen} onOpenChange={setIsAddContactOpen}>
      <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
        <ContactForm
          companies={company ? [company] : []}
          defaultCompanyId={id}
          onSubmit={async (data) => {
            try {
              if (!user || !id) throw new Error('Sua sessão expirou. Entre novamente para adicionar o contato.');
              const { data: created, error } = await insertExternalData<unknown>('contacts', { ...prepareContactWrite(data), user_id: user.id, company_id: id });
              if (error) throw error;
              if (!created) throw new Error('A criação não retornou um contato válido.');
              normalizeExternalContact(created);
              setIsAddContactOpen(false);
              fetchCompanyData();
              return true;
            } catch (error) {
              logger.error('Erro ao adicionar contato:', error);
              toast({ title: 'Erro ao adicionar contato', description: parseApiError(error, 'Tente novamente'), variant: 'destructive' });
              throw error;
            }
          }}
          onCancel={() => setIsAddContactOpen(false)}
          isSubmitting={false}
        />
      </DialogContent>
    </Dialog>
    </>
  );
};

export default EmpresaDetalhe;
