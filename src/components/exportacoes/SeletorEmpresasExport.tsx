import { useState } from 'react';
import { X } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { SeletorBusca } from '@/components/recalculos/SeletorBusca';
import { useBuscaEmpresas, type OpcaoBusca } from '@/hooks/useRecalculos';

interface Props {
  id: string;
  rotulo: string;
  maximo: number;
  escolhidas: OpcaoBusca[];
  onChange: (lista: OpcaoBusca[]) => void;
}

/** Escolhe uma ou várias empresas por nome (maximo = 1 troca a escolha; acima disso acumula sem repetir). */
export function SeletorEmpresasExport({ id, rotulo, maximo, escolhidas, onChange }: Props) {
  const [termo, setTermo] = useState('');
  const busca = useBuscaEmpresas(termo);
  const unica = maximo === 1;

  const escolher = (o: OpcaoBusca | null) => {
    if (!o) return;
    if (unica) { onChange([o]); return; }
    if (!escolhidas.some((e) => e.id === o.id) && escolhidas.length < maximo) onChange([...escolhidas, o]);
    setTermo('');
  };

  return (
    <div className="space-y-2">
      <SeletorBusca
        id={id} rotulo={rotulo} placeholder="Digite ao menos 2 letras do nome"
        termo={termo} onTermo={(t) => { setTermo(t); if (unica && escolhidas.length) onChange([]); }}
        opcoes={busca.data ?? []} carregando={busca.isFetching} erro={busca.isError}
        selecionado={unica ? (escolhidas[0] ?? null) : null} onEscolher={escolher}
      />
      {!unica && (
        <div className="flex flex-wrap gap-1" aria-live="polite">
          {escolhidas.map((e) => (
            <Badge key={e.id} variant="secondary" className="gap-1">
              {e.rotulo}
              <button type="button" aria-label={`Remover ${e.rotulo}`} onClick={() => onChange(escolhidas.filter((x) => x.id !== e.id))}>
                <X className="h-3 w-3" />
              </button>
            </Badge>
          ))}
          <span className="text-xs text-muted-foreground">{escolhidas.length} de {maximo}</span>
        </div>
      )}
    </div>
  );
}
