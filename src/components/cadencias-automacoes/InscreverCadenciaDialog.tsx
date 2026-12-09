import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import {
  Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle,
} from '@/components/ui/dialog';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useAuth } from '@/hooks/useAuth';
import {
  useContatosDaEmpresa,
  useInscreverNaCadencia,
  type CadenciaLinha,
  type InscricaoLinha,
} from '@/hooks/useCadenciasAutomacoes';
import { encontrarInscricao, STATUS_INSCRICAO } from '@/hooks/cadenciasAutomacoesRegras';
import { SeletorEmpresa } from './SeletorEmpresa';

const SEM_CONTATO = 'sem-contato';

interface InscreverCadenciaDialogProps {
  cadencia: CadenciaLinha | null;
  inscricoes: InscricaoLinha[];
  onOpenChange: (aberto: boolean) => void;
}

export function InscreverCadenciaDialog({ cadencia, inscricoes, onOpenChange }: InscreverCadenciaDialogProps) {
  const { user } = useAuth();
  const [empresaId, setEmpresaId] = useState('');
  const [contatoId, setContatoId] = useState(SEM_CONTATO);
  const contatos = useContatosDaEmpresa(empresaId);
  const inscrever = useInscreverNaCadencia();

  const existente = cadencia ? encontrarInscricao(inscricoes, cadencia.id, empresaId) : undefined;

  const fechar = (aberto: boolean) => {
    if (inscrever.isPending) return;
    if (!aberto) {
      setEmpresaId('');
      setContatoId(SEM_CONTATO);
    }
    onOpenChange(aberto);
  };

  const enviar = () => {
    if (!cadencia) return;
    if (existente) {
      const ok = window.confirm(
        `Esta empresa já está nesta cadência (${STATUS_INSCRICAO[existente.status ?? ''] ?? existente.status}, etapa ${existente.current_step ?? 1}). ` +
          'Inscrever de novo reativa e volta para a etapa 1. Continuar?',
      );
      if (!ok) return;
    }
    inscrever.mutate(
      {
        cadenciaId: cadencia.id,
        empresaId,
        contatoId: contatoId === SEM_CONTATO ? '' : contatoId,
        userId: user?.id,
        cadenciaAtiva: cadencia.is_active !== false,
      },
      { onSuccess: () => fechar(false) },
    );
  };

  return (
    <Dialog open={!!cadencia} onOpenChange={fechar}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Inscrever empresa na cadência</DialogTitle>
          <DialogDescription>{cadencia?.name}</DialogDescription>
        </DialogHeader>

        <div className="space-y-4">
          <SeletorEmpresa
            id="insc-empresa"
            value={empresaId}
            onChange={(v) => {
              setEmpresaId(v);
              setContatoId(SEM_CONTATO);
            }}
            disabled={inscrever.isPending}
          />
          <div className="space-y-2">
            <Label htmlFor="insc-contato">Contato (opcional)</Label>
            <Select
              value={contatoId}
              onValueChange={setContatoId}
              disabled={!empresaId || contatos.isLoading || inscrever.isPending}
            >
              <SelectTrigger id="insc-contato"><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value={SEM_CONTATO}>Sem contato específico</SelectItem>
                {(contatos.data ?? []).map((c) => <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          {existente && (
            <p className="rounded-md bg-warning/10 p-2 text-xs text-foreground">
              Esta empresa já está inscrita nesta cadência. Inscrever de novo volta para a etapa 1.
            </p>
          )}
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => fechar(false)} disabled={inscrever.isPending}>Cancelar</Button>
          <Button onClick={enviar} disabled={inscrever.isPending || !empresaId}>
            {inscrever.isPending ? 'Inscrevendo...' : 'Inscrever'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
