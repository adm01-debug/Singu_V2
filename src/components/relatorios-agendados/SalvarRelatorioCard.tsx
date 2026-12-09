import { useState } from 'react';
import { Save } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import { ENTITIES, type EntityKey } from '@/lib/reports/reportEngine';
import { useSalvarRelatorioPersonalizado } from '@/hooks/useRelatoriosAgendados';
import { LIMITES } from '@/hooks/relatoriosAgendadosRegras';

const ENTIDADES = Object.values(ENTITIES);

export function SalvarRelatorioCard() {
  const salvar = useSalvarRelatorioPersonalizado();
  const [nome, setNome] = useState('');
  const [descricao, setDescricao] = useState('');
  const [tipo, setTipo] = useState('table');
  const [entidade, setEntidade] = useState<EntityKey>('contacts');
  const [colunas, setColunas] = useState<string[]>([]);
  const [publico, setPublico] = useState(false);

  const campos = ENTITIES[entidade].fields;

  const alternarColuna = (chave: string) =>
    setColunas((atual) => (atual.includes(chave) ? atual.filter((c) => c !== chave) : [...atual, chave]));

  const trocarEntidade = (e: EntityKey) => {
    setEntidade(e);
    setColunas([]);
  };

  const enviar = () => {
    salvar.mutate(
      {
        nome,
        descricao,
        tipo,
        colunas,
        entidade,
        publico,
        rotulosColunas: Object.fromEntries(campos.map((c) => [c.key, c.label])),
      },
      {
        onSuccess: () => {
          setNome('');
          setDescricao('');
          setColunas([]);
          setPublico(false);
        },
      },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <Save className="h-4 w-4" aria-hidden /> Salvar definição de relatório
        </CardTitle>
        <CardDescription>
          Guarda a entidade e as colunas escolhidas para reutilizar. Relatórios públicos ficam visíveis a todos os usuários.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="rs-nome">Nome</Label>
            <Input id="rs-nome" value={nome} maxLength={LIMITES.nome} onChange={(e) => setNome(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Tipo</Label>
            <Select value={tipo} onValueChange={setTipo}>
              <SelectTrigger aria-label="Tipo do relatório"><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value="table">Tabela</SelectItem>
                <SelectItem value="summary">Resumo</SelectItem>
              </SelectContent>
            </Select>
          </div>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="rs-desc">Descrição (opcional)</Label>
          <Textarea id="rs-desc" value={descricao} maxLength={LIMITES.descricao} rows={2} onChange={(e) => setDescricao(e.target.value)} />
        </div>
        <div className="space-y-1.5">
          <Label>Dados do relatório</Label>
          <Select value={entidade} onValueChange={(v) => trocarEntidade(v as EntityKey)}>
            <SelectTrigger aria-label="Entidade do relatório"><SelectValue /></SelectTrigger>
            <SelectContent>
              {ENTIDADES.map((e) => <SelectItem key={e.key} value={e.key}>{e.label}</SelectItem>)}
            </SelectContent>
          </Select>
        </div>
        <fieldset className="space-y-2">
          <legend className="text-sm font-medium">Colunas</legend>
          <div className="grid gap-2 sm:grid-cols-3">
            {campos.map((c) => (
              <label key={c.key} className="flex items-center gap-2 text-sm">
                <Checkbox checked={colunas.includes(c.key)} onCheckedChange={() => alternarColuna(c.key)} />
                {c.label}
              </label>
            ))}
          </div>
        </fieldset>
        <div className="flex items-center gap-2">
          <Switch id="rs-publico" checked={publico} onCheckedChange={setPublico} />
          <Label htmlFor="rs-publico">Visível a todos os usuários</Label>
        </div>
        <Button onClick={enviar} disabled={salvar.isPending}>
          {salvar.isPending ? 'Salvando...' : 'Salvar relatório'}
        </Button>
      </CardContent>
    </Card>
  );
}
