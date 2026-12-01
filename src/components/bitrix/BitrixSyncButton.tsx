import { useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { Loader2, Upload, CheckCircle2 } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';

interface Props {
  entity: 'contact' | 'company';
  /** id do registro no Singu */
  id: string;
  /** id atual no Bitrix, quando o registro já foi sincronizado antes */
  bitrixId?: number | string | null;
}

/**
 * MKT-045: envia um contato ou empresa do Singu para o Bitrix24.
 *
 * Um registro por clique, de propósito: a edge function `bitrix-outbound` não
 * tem varredura em massa, porque um laço sobre os milhares de registros sem id
 * criaria milhares de cadastros no Bitrix de uma vez.
 */
export function BitrixSyncButton({ entity, id, bitrixId }: Props) {
  const qc = useQueryClient();
  const [enviando, setEnviando] = useState(false);
  const jaSincronizado = bitrixId !== null && bitrixId !== undefined && `${bitrixId}`.trim() !== '';

  const enviar = async () => {
    setEnviando(true);
    try {
      const { data, error } = await supabase.functions.invoke<{ ok: boolean; bitrixId: number; created: boolean }>(
        'bitrix-outbound',
        { body: { entity, id } },
      );
      if (error) throw error;
      if (data?.ok !== true) throw new Error('O Bitrix não confirmou a gravação');
      toast.success(data.created ? `Criado no Bitrix (${data.bitrixId})` : 'Dados atualizados no Bitrix');
      // O id do Bitrix pode ter sido gravado agora: recarrega quem exibe o registro.
      await qc.invalidateQueries({ queryKey: [entity === 'contact' ? 'contacts' : 'companies'] });
    } catch (e) {
      toast.error(parseApiError(e as Error));
    } finally {
      setEnviando(false);
    }
  };

  return (
    <Button
      variant="outline"
      size="sm"
      className="gap-2"
      disabled={enviando}
      onClick={enviar}
      title={jaSincronizado
        ? `Atualiza os dados no Bitrix (id ${bitrixId})`
        : 'Cria este registro no Bitrix e guarda o id aqui'}
    >
      {enviando
        ? <Loader2 className="h-4 w-4 animate-spin" />
        : jaSincronizado ? <CheckCircle2 className="h-4 w-4 text-success" /> : <Upload className="h-4 w-4" />}
      {jaSincronizado ? 'Atualizar no Bitrix' : 'Enviar ao Bitrix'}
    </Button>
  );
}
