import { useState } from 'react';
import { Check, Loader2, Search } from 'lucide-react';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import {
  useBuscaContatos,
  useBuscaEmpresas,
  type ContatoBusca,
  type EmpresaBusca,
} from '@/hooks/useQualidadeCadastro';

interface OpcaoBase {
  id: string;
  titulo: string;
  detalhe?: string;
}

interface ListaProps {
  placeholder: string;
  carregando: boolean;
  erro: boolean;
  termo: string;
  opcoes: OpcaoBase[];
  selecionadoId: string | null;
  aoBuscar: (valor: string) => void;
  aoEscolher: (id: string) => void;
}

function BuscaLista({ placeholder, carregando, erro, termo, opcoes, selecionadoId, aoBuscar, aoEscolher }: ListaProps) {
  const buscou = termo.trim().length >= 2;
  return (
    <div className="space-y-2">
      <div className="relative">
        <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
        <Input
          value={termo}
          onChange={(e) => aoBuscar(e.target.value)}
          placeholder={placeholder}
          className="pl-9"
          aria-label={placeholder}
        />
        {carregando && (
          <Loader2 className="absolute right-3 top-1/2 h-4 w-4 -translate-y-1/2 animate-spin text-muted-foreground" />
        )}
      </div>
      {erro && <p className="text-sm text-destructive">Não foi possível buscar. Tente novamente.</p>}
      {buscou && !carregando && !erro && opcoes.length === 0 && (
        <p className="text-sm text-muted-foreground">Nenhum resultado para essa busca.</p>
      )}
      {opcoes.length > 0 && (
        <ul className="divide-y rounded-md border">
          {opcoes.map((o) => (
            <li key={o.id}>
              <Button
                type="button"
                variant="ghost"
                className="h-auto w-full justify-between rounded-none px-3 py-2 text-left"
                onClick={() => aoEscolher(o.id)}
              >
                <span className="flex flex-col items-start">
                  <span className="text-sm font-medium">{o.titulo}</span>
                  {o.detalhe && <span className="text-xs text-muted-foreground">{o.detalhe}</span>}
                </span>
                {selecionadoId === o.id && <Check className="h-4 w-4 text-primary" aria-label="Selecionado" />}
              </Button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

interface SeletorEmpresaProps {
  selecionadoId: string | null;
  aoEscolher: (empresa: EmpresaBusca) => void;
}

export function SeletorEmpresa({ selecionadoId, aoEscolher }: SeletorEmpresaProps) {
  const [termo, setTermo] = useState('');
  const busca = useBuscaEmpresas(termo);
  const empresas = busca.data ?? [];
  return (
    <BuscaLista
      placeholder="Buscar empresa pelo nome (mín. 2 letras)"
      carregando={busca.isFetching}
      erro={busca.isError}
      termo={termo}
      aoBuscar={setTermo}
      selecionadoId={selecionadoId}
      opcoes={empresas.map((e) => ({ id: e.id, titulo: e.nome_crm, detalhe: e.nome_fantasia ?? undefined }))}
      aoEscolher={(id) => {
        const escolhida = empresas.find((e) => e.id === id);
        if (escolhida) aoEscolher(escolhida);
      }}
    />
  );
}

interface SeletorContatoProps {
  selecionadoId: string | null;
  aoEscolher: (contato: ContatoBusca) => void;
}

export function SeletorContato({ selecionadoId, aoEscolher }: SeletorContatoProps) {
  const [termo, setTermo] = useState('');
  const busca = useBuscaContatos(termo);
  const contatos = busca.data ?? [];
  return (
    <BuscaLista
      placeholder="Buscar contato pelo nome (mín. 2 letras)"
      carregando={busca.isFetching}
      erro={busca.isError}
      termo={termo}
      aoBuscar={setTermo}
      selecionadoId={selecionadoId}
      opcoes={contatos.map((c) => ({
        id: c.id,
        titulo: c.full_name ?? 'Sem nome',
        detalhe: c.apelido ? `Apelido: ${c.apelido}` : 'Sem apelido',
      }))}
      aoEscolher={(id) => {
        const escolhido = contatos.find((c) => c.id === id);
        if (escolhido) aoEscolher(escolhido);
      }}
    />
  );
}
