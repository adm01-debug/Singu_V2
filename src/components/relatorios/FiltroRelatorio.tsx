import { useState } from 'react';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useBuscaEntidade, useVendedores } from '@/hooks/useBibliotecaRelatorios';
import { useTeamUsers } from '@/hooks/useTerritoryAssignments';
import type { RelatorioParam } from '@/domain/relatoriosCatalogo';

interface Props {
  param: RelatorioParam;
  valor: string;
  onChange: (v: string) => void;
}

const TODOS = '__todos__';

function BuscaEntidade({ tipo, param, valor, onChange }: Props & { tipo: 'empresa' | 'contato' }) {
  const [termo, setTermo] = useState('');
  const [escolhido, setEscolhido] = useState('');
  const { data: opcoes = [], isFetching, isError } = useBuscaEntidade(tipo, termo);
  const mostrarLista = termo.trim().length >= 2 && escolhido !== termo;

  return (
    <div className="space-y-1">
      <Input
        id={`f-${param.nome}`}
        placeholder={tipo === 'empresa' ? 'Digite o nome da empresa' : 'Digite o nome do contato'}
        value={escolhido || termo}
        onChange={(e) => { setTermo(e.target.value); setEscolhido(''); onChange(''); }}
        aria-label={param.rotulo}
      />
      {mostrarLista && (
        <ul className="max-h-40 overflow-auto rounded-md border bg-popover text-sm">
          {isFetching && <li className="px-2 py-1 text-muted-foreground">Buscando…</li>}
          {!isFetching && isError && <li className="px-2 py-1 text-destructive">Não foi possível buscar. Tente de novo.</li>}
          {!isFetching && !isError && opcoes.length === 0 && <li className="px-2 py-1 text-muted-foreground">Nada encontrado.</li>}
          {opcoes.map((o) => (
            <li key={o.id}>
              <button type="button" className="w-full px-2 py-1 text-left hover:bg-accent"
                onClick={() => { setEscolhido(o.rotulo); setTermo(o.rotulo); onChange(o.id); }}>{o.rotulo}</button>
            </li>
          ))}
        </ul>
      )}
      {valor && <p className="text-xs text-muted-foreground">Selecionado.</p>}
    </div>
  );
}

export function FiltroRelatorio(props: Props) {
  const { param, valor, onChange } = props;
  const vendedores = useVendedores();
  const usuarios = useTeamUsers(param.tipo === 'usuario');

  let campo: React.ReactNode;
  if (param.tipo === 'empresa' || param.tipo === 'contato') {
    campo = <BuscaEntidade {...props} tipo={param.tipo} />;
  } else if (param.tipo === 'vendedor') {
    campo = (
      <Select value={valor || TODOS} onValueChange={(v) => onChange(v === TODOS ? '' : v)}>
        <SelectTrigger id={`f-${param.nome}`}><SelectValue placeholder="Todos" /></SelectTrigger>
        <SelectContent>
          {!param.obrigatorio && <SelectItem value={TODOS}>Todos</SelectItem>}
          {(vendedores.data ?? []).map((v) => <SelectItem key={v.id} value={String(v.id)}>{v.nome}</SelectItem>)}
        </SelectContent>
      </Select>
    );
  } else if (param.tipo === 'usuario') {
    campo = (
      <Select value={valor || TODOS} onValueChange={(v) => onChange(v === TODOS ? '' : v)}>
        <SelectTrigger id={`f-${param.nome}`}><SelectValue placeholder="Eu" /></SelectTrigger>
        <SelectContent>
          {!param.obrigatorio && <SelectItem value={TODOS}>Eu (usuário logado)</SelectItem>}
          {(usuarios.data ?? []).map((u) => <SelectItem key={u.id} value={u.id}>{u.name}</SelectItem>)}
        </SelectContent>
      </Select>
    );
  } else if (param.tipo === 'select') {
    campo = (
      <Select value={valor || TODOS} onValueChange={(v) => onChange(v === TODOS ? '' : v)}>
        <SelectTrigger id={`f-${param.nome}`}><SelectValue /></SelectTrigger>
        <SelectContent>
          {!param.obrigatorio && <SelectItem value={TODOS}>Qualquer</SelectItem>}
          {(param.opcoes ?? []).map((o) => <SelectItem key={o.valor} value={o.valor}>{o.rotulo}</SelectItem>)}
        </SelectContent>
      </Select>
    );
  } else {
    const type = param.tipo === 'date' ? 'date' : ['text', 'id', 'listaInt'].includes(param.tipo) ? 'text' : 'number';
    campo = <Input id={`f-${param.nome}`} type={type} step={param.tipo === 'num' ? 'any' : undefined} value={valor} onChange={(e) => onChange(e.target.value)} />;
  }

  return (
    <div className="space-y-1">
      <Label htmlFor={`f-${param.nome}`} className="text-xs">
        {param.rotulo}{param.obrigatorio ? ' *' : ''}
      </Label>
      {campo}
      {param.ajuda && <p className="text-xs text-muted-foreground">{param.ajuda}</p>}
    </div>
  );
}
