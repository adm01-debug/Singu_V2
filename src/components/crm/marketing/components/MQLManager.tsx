 import { useState } from 'react';
 import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
 import { Button } from '@/components/ui/button';
 import { Badge } from '@/components/ui/badge';
 import { MQLCriteria, MQLClassification } from '@/hooks/useMQL';
 import { Users, ShieldCheck, Target, ArrowRightLeft, Clock, AlertCircle, Plus, Pencil, Trash2 } from 'lucide-react';
 import { motion } from 'framer-motion';
 import { MQLCriteriaDialog, type MQLCriteriaDraft } from './MQLCriteriaDialog';
 
 interface MQLManagerProps {
   criteria: MQLCriteria[];
   classifications: MQLClassification[];
   onHandoff: (id: string) => void;
   /** Cria ou atualiza um critério. Sem isto a fila de MQL nunca sai de zero. */
   onSaveCriteria: (draft: MQLCriteriaDraft) => void;
   onRemoveCriteria: (id: string) => void;
   isSavingCriteria?: boolean;
 }
 
 export function MQLManager({
   criteria,
   classifications,
   onHandoff,
   onSaveCriteria,
   onRemoveCriteria,
   isSavingCriteria,
 }: MQLManagerProps) {
   // HF-17: o botao "Ver todos os N MQLs" nao tinha handler e a lista ficava travada em 5.
   const [todosVisiveis, setTodosVisiveis] = useState(false);
   const mqls = classifications.filter(c => c.status === 'mql');
   const sqls = classifications.filter(c => c.status === 'sql');
   const [dialogAberto, setDialogAberto] = useState(false);
   const [emEdicao, setEmEdicao] = useState<MQLCriteria | null>(null);
 
   const abrirNovo = () => { setEmEdicao(null); setDialogAberto(true); };
   const abrirEdicao = (c: MQLCriteria) => { setEmEdicao(c); setDialogAberto(true); };
   const salvar = (draft: MQLCriteriaDraft) => { onSaveCriteria(draft); setDialogAberto(false); };
 
   return (
     <div className="space-y-6">
       <div className="grid md:grid-cols-3 gap-4">
         <Card className="bg-primary/[0.02] border-primary/10">
           <CardContent className="pt-6">
             <div className="flex items-center gap-3 mb-4">
               <div className="p-2 rounded-lg bg-primary/10 text-primary">
                 <Target className="w-5 h-5" />
               </div>
               <h3 className="font-semibold">Critérios Ativos</h3>
               <Button size="sm" variant="ghost" className="ml-auto h-8 gap-1.5 text-xs" onClick={abrirNovo}>
                 <Plus className="w-3.5 h-3.5" /> Novo
               </Button>
             </div>
             <div className="space-y-2">
               {criteria.map(c => (
                 <div key={c.id} className="flex items-center gap-2 text-sm p-2 bg-background rounded border border-border/50">
                   <span className="truncate flex-1">{c.name}</span>
                   {!c.is_active && <Badge variant="outline" className="text-[10px] shrink-0">Inativo</Badge>}
                   <Badge variant="secondary" className="text-[10px] shrink-0">Score {c.conditions.min_score || 0}+</Badge>
                   <Button
                     size="icon" variant="ghost" className="h-7 w-7 shrink-0"
                     onClick={() => abrirEdicao(c)} aria-label={`Editar ${c.name}`}
                   >
                     <Pencil className="w-3.5 h-3.5" />
                   </Button>
                   <Button
                     size="icon" variant="ghost" className="h-7 w-7 shrink-0 text-destructive hover:text-destructive"
                     onClick={() => onRemoveCriteria(c.id)} aria-label={`Remover ${c.name}`}
                   >
                     <Trash2 className="w-3.5 h-3.5" />
                   </Button>
                 </div>
               ))}
               {criteria.length === 0 && (
                 <div className="text-center py-4 space-y-2">
                   <p className="text-xs text-muted-foreground italic">
                     Nenhum critério definido — sem isto nenhum lead é qualificado.
                   </p>
                   <Button size="sm" variant="outline" className="h-8 gap-1.5 text-xs" onClick={abrirNovo}>
                     <Plus className="w-3.5 h-3.5" /> Criar o primeiro critério
                   </Button>
                 </div>
               )}
             </div>
           </CardContent>
         </Card>
 
         <Card className="md:col-span-2">
           <CardHeader className="pb-2">
             <div className="flex items-center justify-between">
               <CardTitle className="text-base flex items-center gap-2">
                 <Users className="w-4 h-4 text-primary" />
                 Fila de Qualificação
               </CardTitle>
               <div className="flex gap-2">
                 <Badge variant="outline" className="text-[10px]">{mqls.length} MQLs</Badge>
                 <Badge variant="outline" className="text-[10px] text-emerald-600 bg-emerald-50 border-emerald-100">{sqls.length} SQLs</Badge>
               </div>
             </div>
           </CardHeader>
           <CardContent>
             <div className="space-y-3">
               {mqls.slice(0, todosVisiveis ? mqls.length : 5).map((m) => (
                 <motion.div 
                   key={m.id}
                   initial={{ opacity: 0, x: -10 }}
                   animate={{ opacity: 1, x: 0 }}
                   className="flex items-center justify-between p-3 rounded-xl border border-border/50 bg-muted/20 hover:bg-muted/30 transition-colors"
                 >
                   <div className="flex items-center gap-3">
                     <div className="w-10 h-10 rounded-full bg-primary/10 flex items-center justify-center font-bold text-primary text-xs">
                       {m.score_snapshot}
                     </div>
                     <div>
                       <p className="text-sm font-medium">Lead #{m.contact_id.slice(-4).toUpperCase()}</p>
                       <div className="flex items-center gap-2 mt-0.5">
                         <Clock className="w-3 h-3 text-muted-foreground" />
                         <span className="text-[10px] text-muted-foreground">
                           Qualificado em {new Date(m.qualified_at).toLocaleDateString()}
                         </span>
                       </div>
                     </div>
                   </div>
                   <Button 
                     size="sm" 
                     className="gap-2 h-8 text-xs bg-emerald-600 hover:bg-emerald-700"
                     onClick={() => onHandoff(m.id)}
                   >
                     <ArrowRightLeft className="w-3 h-3" /> Promover SQL
                   </Button>
                 </motion.div>
               ))}
               {mqls.length === 0 && (
                 <div className="text-center py-12">
                   <ShieldCheck className="w-12 h-12 text-muted-foreground/20 mx-auto mb-3" />
                   <p className="text-sm text-muted-foreground">Sem leads aguardando handoff no momento.</p>
                 </div>
               )}
               {mqls.length > 5 && (
                <Button variant="ghost" size="sm" className="w-full text-[10px] text-muted-foreground uppercase tracking-widest h-8" onClick={() => setTodosVisiveis(v => !v)}>
                  {todosVisiveis ? "Mostrar menos" : `Ver todos os ${mqls.length} MQLs`}
                 </Button>
               )}
             </div>
           </CardContent>
         </Card>
       </div>
 
       <Card className="border-amber-200 bg-amber-50/30">
         <CardContent className="py-4 flex items-center gap-3">
           <AlertCircle className="w-5 h-5 text-amber-500 shrink-0" />
           <div className="text-xs">
             <span className="font-bold text-amber-900">IA Insight:</span> 
             <span className="text-amber-800 ml-1">
               Seu SLA de handoff (MQL → SQL) está em 14 minutos. Leads contactados nos primeiros 5 minutos convertem 8x mais. 
               Considere ativar o roteamento automático de SDRs.
             </span>
           </div>
         </CardContent>
       </Card>
 
       <MQLCriteriaDialog
         open={dialogAberto}
         onOpenChange={setDialogAberto}
         criteria={emEdicao}
         onSave={salvar}
         isSaving={isSavingCriteria}
       />
     </div>
   );
 }