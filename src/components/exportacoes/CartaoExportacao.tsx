import { useState } from 'react';
import { Download, Loader2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Switch } from '@/components/ui/switch';
import { SeletorEmpresasExport } from '@/components/exportacoes/SeletorEmpresasExport';
import { MAXIMO_EMPRESAS_LOTE, validarExportacao, type Campo, type Exportacao } from '@/hooks/exportacoesCatalogo';
import { LIMITE_PADRAO, SITUACOES_EMPRESA } from '@/hooks/exportacoes.regras';
import { useExecutarExportacao } from '@/hooks/useExportacoes';
import { useVendedores } from '@/hooks/useBibliotecaRelatorios';
import type { OpcaoBusca } from '@/hooks/useRecalculos';

const TODOS = '__todos__';

function CampoDoFormulario({ campo, idBase, valores, onValor, empresas, onEmpresas }: {
  campo: Campo; idBase: string; valores: Record<string, string>; onValor: (k: string, v: string) => void;
  empresas: OpcaoBusca[]; onEmpresas: (l: OpcaoBusca[]) => void;
}) {
  const vendedores = useVendedores();
  const id = `${idBase}-${campo.chave}`;
  switch (campo.chave) {
    case 'empresa': case 'empresas':
      return <SeletorEmpresasExport id={id} rotulo={campo.rotulo} maximo={campo.chave === 'empresa' ? 1 : MAXIMO_EMPRESAS_LOTE} escolhidas={empresas} onChange={onEmpresas} />;
    case 'empresaOpcional':
      return <SeletorEmpresasExport id={id} rotulo={campo.rotulo} maximo={1} escolhidas={empresas} onChange={onEmpresas} />;
    case 'situacaoEmpresa':
      return (
        <div className="space-y-1">
          <Label htmlFor={id}>{campo.rotulo}</Label>
          <Select value={valores.situacaoEmpresa || TODOS} onValueChange={(v) => onValor('situacaoEmpresa', v === TODOS ? '' : v)}>
            <SelectTrigger id={id} className="w-56"><SelectValue placeholder="Todas" /></SelectTrigger>
            <SelectContent>
              <SelectItem value={TODOS}>Todas</SelectItem>
              {SITUACOES_EMPRESA.map((s) => <SelectItem key={s} value={s}>{s}</SelectItem>)}
            </SelectContent>
          </Select>
        </div>
      );
    case 'minhaCarteira': case 'soClientes':
      return (
        <div className="flex items-center gap-2">
          <Switch id={id} checked={valores[campo.chave] === 'sim'} onCheckedChange={(c) => onValor(campo.chave, c ? 'sim' : 'nao')} />
          <Label htmlFor={id}>{campo.rotulo}</Label>
        </div>
      );
    case 'vendedor':
      return (
        <div className="space-y-1">
          <Label htmlFor={id}>{campo.rotulo}</Label>
          <Select value={valores.vendedor || TODOS} onValueChange={(v) => onValor('vendedor', v === TODOS ? '' : v)}>
            <SelectTrigger id={id} className="w-56"><SelectValue placeholder="Todos" /></SelectTrigger>
            <SelectContent>
              <SelectItem value={TODOS}>Todos</SelectItem>
              {(vendedores.data ?? []).map((v) => <SelectItem key={v.id} value={String(v.id)}>{v.nome}</SelectItem>)}
            </SelectContent>
          </Select>
          {vendedores.isError && <p className="text-xs text-destructive">Não foi possível carregar os vendedores.</p>}
        </div>
      );
    default: {
      const data = campo.chave === 'de' || campo.chave === 'ate';
      const numerico = campo.chave === 'quantidade' || campo.chave === 'inicio';
      return (
        <div className="space-y-1">
          <Label htmlFor={id}>{campo.rotulo}</Label>
          <Input
            id={id} className={data ? 'w-44' : 'w-56'} type={data ? 'date' : 'text'} inputMode={numerico ? 'numeric' : undefined}
            value={valores[campo.chave] ?? (campo.chave === 'quantidade' ? String(LIMITE_PADRAO) : '')}
            onChange={(e) => onValor(campo.chave, e.target.value)}
          />
          {campo.ajuda && <p className="text-xs text-muted-foreground">{campo.ajuda}</p>}
        </div>
      );
    }
  }
}

export function CartaoExportacao({ exportacao }: { exportacao: Exportacao }) {
  const [valores, setValores] = useState<Record<string, string>>({ minhaCarteira: 'sim' });
  const [empresas, setEmpresas] = useState<OpcaoBusca[]>([]);
  const exportar = useExecutarExportacao();
  const entrada = { campos: valores, empresas: empresas.map((e) => e.id) };
  const erro = validarExportacao(exportacao, { ...entrada, userId: '' });

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center justify-between gap-2 text-base">
          {exportacao.titulo}<Badge variant="outline" className="uppercase">{exportacao.formato}</Badge>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">{exportacao.descricao}</p>
        <div className="flex flex-wrap items-end gap-3">
          {exportacao.campos.map((c) => (
            <CampoDoFormulario key={c.chave} campo={c} idBase={exportacao.id} valores={valores} empresas={empresas} onEmpresas={setEmpresas}
              onValor={(k, v) => setValores((o) => ({ ...o, [k]: v }))} />
          ))}
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <Button size="sm" disabled={!!erro || exportar.isPending} onClick={() => exportar.mutate({ exportacao, valores: entrada })}>
          {exportar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Download className="mr-1 h-4 w-4" />}Baixar
        </Button>
      </CardContent>
    </Card>
  );
}
