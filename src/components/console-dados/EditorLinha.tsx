import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Textarea } from '@/components/ui/textarea';
import { camposDescartados, lerObjetoJson } from '@/hooks/consoleDados.regras';

interface Props {
  aberto: boolean;
  titulo: string;
  tabela: string;
  inicial: string;
  salvando: boolean;
  onSalvar: (json: string) => void;
  onFechar: () => void;
}

export function EditorLinha({ aberto, titulo, tabela, inicial, salvando, onSalvar, onFechar }: Props) {
  const [json, setJson] = useState(inicial);
  useEffect(() => { if (aberto) setJson(inicial); }, [aberto, inicial]);
  const lido = lerObjetoJson(json);
  const erro = 'erro' in lido ? lido.erro : null;
  const ignorados = 'dados' in lido ? camposDescartados(lido.dados) : [];

  return (
    <Dialog open={aberto} onOpenChange={(o) => { if (!o) onFechar(); }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{titulo}</DialogTitle>
          <DialogDescription>Tabela {tabela}. Informe os campos em JSON. A linha sempre fica no seu nome.</DialogDescription>
        </DialogHeader>
        <Textarea aria-label="Dados da linha em JSON" rows={10} className="font-mono text-xs" value={json} onChange={(e) => setJson(e.target.value)} />
        {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}
        {ignorados.length > 0 && <p className="text-sm text-muted-foreground">Estes campos são protegidos e serão ignorados: {ignorados.join(', ')}.</p>}
        <DialogFooter>
          <Button variant="outline" onClick={onFechar}>Cancelar</Button>
          <Button disabled={!!erro || salvando} onClick={() => onSalvar(json)}>{salvando ? 'Salvando…' : 'Salvar'}</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
