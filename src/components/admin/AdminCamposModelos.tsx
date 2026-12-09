import { useState } from 'react';
import { FileText, ListPlus } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  separarOpcoes, useAcaoCarteira, useCamposEModelos, validarCampoPersonalizado, validarModeloMensagem,
  type EntidadeCampo, type TipoCampo, type TipoModelo,
} from '@/hooks/useCarteiraAdmin';

const ENTIDADES: Record<EntidadeCampo, string> = { company: 'Empresa', contact: 'Contato', deal: 'Negócio', proposal: 'Proposta' };
const TIPOS: Record<TipoCampo, string> = {
  text: 'Texto', number: 'Número', date: 'Data', boolean: 'Sim/Não', select: 'Seleção única',
  multiselect: 'Seleção múltipla', url: 'Link', email: 'E-mail', phone: 'Telefone',
};
const TIPOS_MODELO: Record<TipoModelo, string> = { whatsapp: 'WhatsApp', email: 'E-mail', call: 'Ligação', meeting: 'Reunião', note: 'Nota' };

function Estado({ carregando, erro, vazio, onRetry }: { carregando: boolean; erro: boolean; vazio: boolean; onRetry: () => void }) {
  if (carregando) return <Skeleton className="h-12 w-full" />;
  if (erro) return <p className="text-sm text-destructive">Não foi possível carregar. <button className="underline" onClick={onRetry}>Tentar de novo</button></p>;
  if (vazio) return <p className="text-sm text-muted-foreground">Nada cadastrado ainda.</p>;
  return null;
}

function NovoCampo() {
  const criar = useAcaoCarteira('Campo personalizado criado.');
  const { campos } = useCamposEModelos();
  const [entidade, setEntidade] = useState<EntidadeCampo>('company');
  const [tipo, setTipo] = useState<TipoCampo>('text');
  const [nome, setNome] = useState('');
  const [rotulo, setRotulo] = useState('');
  const [opcoes, setOpcoes] = useState('');
  const [tocado, setTocado] = useState(false);
  const lista = tipo === 'select' || tipo === 'multiselect' ? separarOpcoes(opcoes) : [];
  const erro = tocado ? validarCampoPersonalizado(nome, rotulo, tipo, lista) : null;

  const enviar = () => {
    setTocado(true);
    if (validarCampoPersonalizado(nome, rotulo, tipo, lista)) return;
    criar.mutate({ acao: 'criar_campo_personalizado', entidade, nome_campo: nome.trim(), rotulo: rotulo.trim(), tipo, opcoes: lista.length ? lista : undefined },
      { onSuccess: () => { setNome(''); setRotulo(''); setOpcoes(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><ListPlus className="h-4 w-4" /> Campos personalizados</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1"><Label>Vale para</Label>
            <Select value={entidade} onValueChange={(v) => setEntidade(v as EntidadeCampo)}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(ENTIDADES).map(([k, v]) => <SelectItem key={k} value={k}>{v}</SelectItem>)}</SelectContent>
            </Select></div>
          <div className="space-y-1"><Label>Tipo</Label>
            <Select value={tipo} onValueChange={(v) => setTipo(v as TipoCampo)}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(TIPOS).map(([k, v]) => <SelectItem key={k} value={k}>{v}</SelectItem>)}</SelectContent>
            </Select></div>
          <div className="space-y-1"><Label htmlFor="cp-rotulo">Rótulo (como aparece)</Label><Input id="cp-rotulo" value={rotulo} onChange={(e) => setRotulo(e.target.value)} /></div>
          <div className="space-y-1"><Label htmlFor="cp-nome">Nome técnico</Label><Input id="cp-nome" value={nome} placeholder="ex.: segmento_cliente" onChange={(e) => setNome(e.target.value)} /></div>
        </div>
        {(tipo === 'select' || tipo === 'multiselect') && (
          <div className="space-y-1"><Label htmlFor="cp-opcoes">Opções (separe por vírgula)</Label><Input id="cp-opcoes" value={opcoes} onChange={(e) => setOpcoes(e.target.value)} /></div>
        )}
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" variant="outline" onClick={enviar} disabled={criar.isPending}>Criar campo</Button></div>
        <Estado carregando={campos.isLoading} erro={campos.isError} vazio={!campos.isLoading && !campos.isError && (campos.data?.length ?? 0) === 0} onRetry={() => void campos.refetch()} />
        <ul className="space-y-1">
          {(campos.data ?? []).slice(0, 12).map((c) => (
            <li key={c.id} className="flex items-center justify-between rounded-md border px-3 py-2 text-sm">
              <span>{c.field_label} <span className="text-xs text-muted-foreground">({c.field_name})</span></span>
              <Badge variant="secondary">{ENTIDADES[c.entity_type as EntidadeCampo] ?? c.entity_type}</Badge>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}

function NovoModelo() {
  const criar = useAcaoCarteira('Modelo de mensagem criado.');
  const { modelos } = useCamposEModelos();
  const [nome, setNome] = useState('');
  const [tipo, setTipo] = useState<TipoModelo>('whatsapp');
  const [conteudo, setConteudo] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarModeloMensagem(nome, conteudo) : null;

  const enviar = () => {
    setTocado(true);
    if (validarModeloMensagem(nome, conteudo)) return;
    criar.mutate({ acao: 'criar_modelo_mensagem', nome: nome.trim(), conteudo: conteudo.trim(), tipo },
      { onSuccess: () => { setNome(''); setConteudo(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><FileText className="h-4 w-4" /> Modelos de mensagem da equipe</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1"><Label htmlFor="mm-nome">Nome</Label><Input id="mm-nome" value={nome} onChange={(e) => setNome(e.target.value)} /></div>
          <div className="space-y-1"><Label>Canal</Label>
            <Select value={tipo} onValueChange={(v) => setTipo(v as TipoModelo)}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(TIPOS_MODELO).map(([k, v]) => <SelectItem key={k} value={k}>{v}</SelectItem>)}</SelectContent>
            </Select></div>
        </div>
        <div className="space-y-1"><Label htmlFor="mm-conteudo">Texto</Label><Textarea id="mm-conteudo" rows={4} value={conteudo} onChange={(e) => setConteudo(e.target.value)} /></div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" variant="outline" onClick={enviar} disabled={criar.isPending}>Criar modelo</Button></div>
        <Estado carregando={modelos.isLoading} erro={modelos.isError} vazio={!modelos.isLoading && !modelos.isError && (modelos.data?.length ?? 0) === 0} onRetry={() => void modelos.refetch()} />
        <ul className="space-y-1">
          {(modelos.data ?? []).slice(0, 12).map((m) => (
            <li key={m.id} className="flex items-center justify-between rounded-md border px-3 py-2 text-sm">
              <span>{m.name}</span><Badge variant="secondary">{TIPOS_MODELO[m.type as TipoModelo] ?? m.type}</Badge>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}

export function AdminCamposModelos() {
  return <><NovoCampo /><NovoModelo /></>;
}
