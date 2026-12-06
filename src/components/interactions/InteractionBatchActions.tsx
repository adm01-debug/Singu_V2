 import { useState } from 'react';
import { Download, Trash2, Tag, CheckCircle2, Loader2 } from 'lucide-react';
 import { Button } from '@/components/ui/button';
 import { Badge } from '@/components/ui/badge';
 import { motion, AnimatePresence } from 'framer-motion';
 import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useQueryClient } from '@tanstack/react-query';
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from '@/components/ui/popover';
import { Input } from '@/components/ui/input';
 import type { Interaction } from '@/hooks/useInteractions';
 
 interface InteractionBatchActionsProps {
   selectedIds: string[];
   interactions: Interaction[];
   onClearSelection: () => void;
   onDelete?: (ids: string[]) => Promise<void>;
 }
 
 export function InteractionBatchActions({ 
   selectedIds, 
   interactions, 
   onClearSelection,
   onDelete 
 }: InteractionBatchActionsProps) {
   const { user } = useAuth();
  const queryClient = useQueryClient();
  const [tagOpen, setTagOpen] = useState(false);
  const [tagInput, setTagInput] = useState('');
  const [applyingTag, setApplyingTag] = useState(false);

  const count = selectedIds.length;
   if (count === 0) return null;

  const handleApplyTag = async () => {
    const tag = tagInput.trim();
    if (!tag) {
      toast.error('Informe a tag a aplicar.');
      return;
    }
    if (!user) {
      toast.error('Sessão expirada. Entre novamente.');
      return;
    }

    setApplyingTag(true);
    try {
      const { data: rows, error: readError } = await supabase
        .from('interactions')
        .select('id, tags')
        .eq('user_id', user.id)
        .in('id', selectedIds);
      if (readError) throw readError;

      const updates = (rows ?? []).map((row) => {
        const existing = Array.isArray(row.tags) ? (row.tags as string[]) : [];
        const nextTags = existing.includes(tag) ? existing : [...existing, tag];
        return { id: row.id, tags: nextTags };
      });

      const results = await Promise.all(
        updates.map(({ id, tags }) =>
          supabase.from('interactions').update({ tags }).eq('user_id', user.id).eq('id', id)
        )
      );
      const failed = results.filter((r) => r.error).length;
      if (results.length > 0 && failed === results.length) {
        throw new Error(results[0]?.error?.message ?? 'Falha ao aplicar a tag.');
      }

      await queryClient.invalidateQueries({ queryKey: ['interactions'] });
      toast.success(
        failed > 0
          ? 'Tag "' + tag + '" aplicada em ' + (results.length - failed) + ' de ' + results.length + '.'
          : 'Tag "' + tag + '" aplicada em ' + results.length + ' interações.'
      );
      setTagInput('');
      setTagOpen(false);
      onClearSelection();
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Falha ao aplicar a tag.');
    } finally {
      setApplyingTag(false);
    }
  };
 
   const handleExportCSV = () => {
     const selected = interactions.filter(i => selectedIds.includes(i.id));
     const headers = ['Data', 'Título', 'Tipo', 'Sentimento', 'Conteúdo'];
     const rows = selected.map(i => [
       new Date(i.created_at ?? 0).toLocaleDateString(),
       i.title,
       i.type,
       i.sentiment || 'neutral',
       (i.content || '').replace(/\n/g, ' ')
     ]);
     
     const csvContent = [headers, ...rows].map(e => e.join(',')).join('\n');
     const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
     const url = URL.createObjectURL(blob);
     const link = document.createElement('a');
     link.setAttribute('href', url);
     link.setAttribute('download', `interacoes_export_${Date.now()}.csv`);
     link.click();
     toast.success(`${count} interações exportadas com sucesso!`);
   };
 
   return (
     <AnimatePresence mode="wait">
       <motion.div 
         initial={{ y: 50, opacity: 0 }}
         animate={{ y: 0, opacity: 1 }}
         exit={{ y: 50, opacity: 0 }}
         className="fixed bottom-6 left-1/2 -translate-x-1/2 z-50 px-4 py-3 bg-foreground text-background rounded-full shadow-2xl border border-border flex items-center gap-4 min-w-[300px]"
       >
         <div className="flex items-center gap-2 border-r border-background/20 pr-4">
           <Badge variant="secondary" className="bg-primary text-primary-foreground font-mono">
             {count}
           </Badge>
           <span className="text-sm font-medium">selecionados</span>
         </div>
         
         <div className="flex items-center gap-2">
           <Button 
             variant="ghost" 
             size="sm" 
             onClick={handleExportCSV}
             className="h-8 text-background hover:bg-background/10 gap-1.5"
           >
             <Download className="w-4 h-4" />
             CSV
           </Button>
           
<Popover open={tagOpen} onOpenChange={setTagOpen}>
            <PopoverTrigger asChild>
              <Button
                variant="ghost"
                size="sm"
                className="h-8 text-background hover:bg-background/10 gap-1.5"
              >
                <Tag className="w-4 h-4" />
                Tag
              </Button>
            </PopoverTrigger>
            <PopoverContent className="w-64 space-y-2" align="center">
              <p className="text-xs font-medium text-foreground">Aplicar tag em {count} interações</p>
              <Input
                value={tagInput}
                onChange={(e) => setTagInput(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter') {
                    e.preventDefault();
                    void handleApplyTag();
                  }
                }}
                placeholder="Ex.: follow-up"
                maxLength={40}
                disabled={applyingTag}
              />
              <Button
                size="sm"
                className="w-full"
                onClick={() => void handleApplyTag()}
                disabled={applyingTag || !tagInput.trim()}
              >
                {applyingTag ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Aplicar'}
              </Button>
            </PopoverContent>
          </Popover>
 
           {onDelete && (
             <Button 
               variant="ghost" 
               size="sm" 
               onClick={() => onDelete(selectedIds)}
               className="h-8 text-destructive hover:bg-destructive/10 gap-1.5"
             >
               <Trash2 className="w-4 h-4" />
               Excluir
             </Button>
           )}
         </div>
         
         <Button 
           variant="ghost" 
           size="icon" 
           onClick={onClearSelection}
           aria-label="Limpar seleção"
           className="h-8 w-8 text-background hover:bg-background/20 rounded-full"
         >
           <CheckCircle2 className="w-5 h-5" />
         </Button>
       </motion.div>
     </AnimatePresence>
   );
 }