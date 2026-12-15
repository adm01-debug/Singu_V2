 import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
 import { Eye, Volume2, Fingerprint, Save } from 'lucide-react';
 import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
 import { Label } from '@/components/ui/label';
 import { Button } from '@/components/ui/button';
 import { Slider } from '@/components/ui/slider';
 import { useContactBehavior } from '@/hooks/useContactBehavior';
import type { ContactBehavior } from '@/hooks/useContactBehavior';
 import { useState, useEffect, useMemo } from 'react';
 import { NLPCalibrationCard } from '@/components/nlp/NLPCalibrationCard';
 import { useQuery } from '@tanstack/react-query';
 import { supabase } from '@/integrations/supabase/client';
 import { useAuth } from '@/hooks/useAuth';

interface Props {
  contactId: string;
}

export function VakSubTab({ contactId }: Props) {
  const { behavior, updateBehavior, isLoading } = useContactBehavior(contactId);
  const [formData, setFormData] = useState<Partial<ContactBehavior>>({});

  useEffect(() => {
    if (behavior) setFormData(behavior);
  }, [behavior]);

   const { user } = useAuth();
   const { data: vakHistory } = useQuery({
     queryKey: ['vak-history', contactId, user?.id],
     queryFn: async () => {
       const { data, error } = await supabase
         .from('vak_analysis_history')
          .select('id, contact_id, created_at, auditory_score, auditory_words, digital_score, digital_words, kinesthetic_score, kinesthetic_words, visual_score, visual_words, user_id')
         .eq('contact_id', contactId)
         .order('created_at', { ascending: false })
         .limit(1);
       if (error) throw error;
       return data;
     },
     enabled: !!user && !!contactId,
     staleTime: 5 * 60_000,
     refetchOnWindowFocus: false,
   });
 
   const latestVAK = useMemo(() => {
     if (!vakHistory || vakHistory.length === 0) return undefined;
     const latest = vakHistory[0];
     const scores = {
       visual: Number(latest.visual_score) || 0,
       auditory: Number(latest.auditory_score) || 0,
       kinesthetic: Number(latest.kinesthetic_score) || 0,
       digital: Number(latest.digital_score) || 0
     };
     
     const maxScore = Math.max(...Object.values(scores));
     const dominant = (Object.keys(scores) as Array<keyof typeof scores>).find(k => scores[k] === maxScore) || 'digital';
     
     return {
       ...scores,
       dominant,
       words: (latest.visual_words as string[]) || []
     };
   }, [vakHistory]);

   if (isLoading) return <div>Carregando...</div>;

   return (
     <div className="grid gap-6 md:grid-cols-2">
       <NLPCalibrationCard contactId={contactId} latestVAK={latestVAK} />
       
       <Card>
         <CardHeader>
           <CardTitle className="text-sm font-bold uppercase flex items-center justify-between">
             <div className="flex items-center gap-2">
               <Fingerprint className="h-4 w-4 text-primary" />
               Ajuste Manual VAK
             </div>
           </CardTitle>
         </CardHeader>
         <CardContent className="space-y-6">
           <div className="grid gap-3 grid-cols-1">
             {[
               { id: 'visual', label: 'Visual', icon: Eye, color: 'text-blue-500', desc: 'Imagens, cores e apresentações' },
               { id: 'auditivo', label: 'Auditivo', icon: Volume2, color: 'text-green-500', desc: 'Tom de voz, diálogos e sons' },
               { id: 'cinestesico', label: 'Cinestésico', icon: Fingerprint, color: 'text-orange-500', desc: 'Sensações e experiências práticas' },
             ].map((item) => (
               <div 
                 key={item.id}
                 onClick={() => setFormData({ ...formData, vak_primary: item.id as 'visual' | 'auditivo' | 'cinestesico' })}
                 className={`p-3 rounded-lg border-2 cursor-pointer transition-all ${formData.vak_primary === item.id ? 'border-primary bg-primary/5' : 'border-transparent bg-muted/50 hover:bg-muted'}`}
               >
                 <div className="flex items-center gap-2 mb-1">
                   <item.icon className={`h-4 w-4 ${item.color}`} />
                   <span className="font-bold text-xs">{item.label}</span>
                 </div>
                 <p className="text-[10px] text-muted-foreground">{item.desc}</p>
               </div>
             ))}
           </div>
 
           <div className="space-y-2">
             <Label className="text-xs">Confirmar Canal Primário</Label>
             <Select 
               value={formData.vak_primary} 
               onValueChange={(val) => setFormData({ ...formData, vak_primary: val as 'visual' | 'auditivo' | 'cinestesico' })}
             >
               <SelectTrigger className="h-8 text-xs">
                 <SelectValue placeholder="Selecione o canal" />
               </SelectTrigger>
               <SelectContent>
                 <SelectItem value="visual">Visual</SelectItem>
                 <SelectItem value="auditivo">Auditivo</SelectItem>
                 <SelectItem value="cinestesico">Cinestésico</SelectItem>
               </SelectContent>
             </Select>
           </div>
 
           <div className="space-y-4">
             {[
               { field: 'vak_visual' as const, label: 'Intensidade Visual' },
               { field: 'vak_auditory' as const, label: 'Intensidade Auditiva' },
               { field: 'vak_kinesthetic' as const, label: 'Intensidade Cinestésica' },
             ].map(({ field, label }) => (
               <div key={field} className="space-y-2">
                 <Label className="text-xs">
                   {label} ({formData[field] ?? 0}%)
                 </Label>
                 <Slider
                   value={[formData[field] ?? 0]}
                   min={0}
                   max={100}
                   step={1}
                   onValueChange={(val) => setFormData({ ...formData, [field]: val[0] })}
                 />
               </div>
             ))}
           </div>

           {formData.vak_primary && (
             <p className="rounded-md bg-muted/50 p-3 text-[11px] text-muted-foreground">
               {formData.vak_primary === 'visual' && 'Dominância Visual: prefere gráficos, apresentações e e-mails estruturados.'}
               {formData.vak_primary === 'auditivo' && 'Dominância Auditiva: prefere chamadas, discussões verbais e clareza no tom.'}
               {formData.vak_primary === 'cinestesico' && 'Dominância Cinestésica: valoriza o toque, demonstrações e confiança.'}
             </p>
           )}

           <Button className="w-full gap-2 h-9 text-xs" onClick={() => updateBehavior(formData)}>
             <Save className="h-4 w-4" />
             Salvar Calibração
           </Button>
         </CardContent>
       </Card>
     </div>
   );
}
