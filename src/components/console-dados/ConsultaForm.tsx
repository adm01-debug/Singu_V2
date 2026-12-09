import { Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { validarConsulta, type ConsultaConsole } from '@/hooks/useConsoleDados';

interface Props {
  valor: ConsultaConsole;
  tabelas: readonly string[];
  onChange: (v: ConsultaConsole) => void;
  onBuscar: () => void;
  carregando: boolean;
}

export function ConsultaForm({ valor, tabelas, onChange, onBuscar, carregando }: Props) {
  const set = <K extends keyof ConsultaConsole>(k: K, v: ConsultaConsole[K]) => onChange({ ...valor, [k]: v });
  const validacao = validarConsulta(valor, tabelas);
  const erro = 'erro' in validacao && valor.tabela ? validacao.erro : null;

  return (
    <div className="space-y-3">
      <div className="grid gap-3 sm:grid-cols-2">
        <div className="space-y-1">
          <Label htmlFor="cd-tabela">Tabela</Label>
          <Select value={valor.tabela} onValueChange={(v) => set('tabela', v)}>
            <SelectTrigger id="cd-tabela"><SelectValue placeholder="Escolha a tabela" /></SelectTrigger>
            <SelectContent>{tabelas.map((t) => <SelectItem key={t} value={t}>{t}</SelectItem>)}</SelectContent>
          </Select>
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div className="space-y-1">
            <Label htmlFor="cd-ordem">Ordenar por</Label>
            <Input id="cd-ordem" value={valor.ordem} onChange={(e) => set('ordem', e.target.value)} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="cd-direcao">Sentido</Label>
            <Select value={valor.direcao} onValueChange={(v) => set('direcao', v === 'asc' ? 'asc' : 'desc')}>
              <SelectTrigger id="cd-direcao"><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value="desc">Mais novos primeiro</SelectItem>
                <SelectItem value="asc">Mais antigos primeiro</SelectItem>
              </SelectContent>
            </Select>
          </div>
        </div>
      </div>
      <div className="space-y-1">
        <Label htmlFor="cd-filtros">Filtros (um por linha, campo=valor)</Label>
        <Textarea id="cd-filtros" rows={2} placeholder="status=ativo" value={valor.filtros} onChange={(e) => set('filtros', e.target.value)} />
      </div>
      <div className="flex flex-wrap items-end gap-3">
        <div className="space-y-1">
          <Label htmlFor="cd-linhas">Linhas</Label>
          <Input id="cd-linhas" className="w-24" inputMode="numeric" value={valor.linhas} onChange={(e) => set('linhas', e.target.value)} />
        </div>
        <div className="space-y-1">
          <Label htmlFor="cd-inicio">Começar na linha</Label>
          <Input id="cd-inicio" className="w-28" inputMode="numeric" value={valor.inicio} onChange={(e) => set('inicio', e.target.value)} />
        </div>
        <Button onClick={onBuscar} disabled={carregando || !valor.tabela || !!erro}><Search className="mr-2 h-4 w-4" />Consultar</Button>
      </div>
      {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}
    </div>
  );
}
