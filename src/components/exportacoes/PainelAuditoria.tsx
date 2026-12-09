import { useState } from 'react';
import { Search } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import {
  camposAlterados, descreverAcaoAuditoria, DIAS_AUDITORIA_PADRAO, LIMITE_AUDITORIA_MAXIMO, LIMITE_AUDITORIA_PADRAO,
  mensagemDeErroExportacao, validarDiasAuditoria, validarQuantidade, validarRegistroAuditoria, validarTabelaAuditoria,
} from '@/hooks/exportacoes.regras';
import {
  useHistoricoDoRegistro, useLogDeAcessos, useResumoAuditoria, type ConsultaHistorico,
} from '@/hooks/useExportacoes';

const fmt = (iso: string) => new Date(iso).toLocaleString('pt-BR');

function Estado({ carregando, erro, vazio }: { carregando: boolean; erro: unknown; vazio: boolean }) {
  if (carregando) return <Skeleton className="h-24 w-full" />;
  if (erro) return <Alert variant="destructive"><AlertDescription>{mensagemDeErroExportacao(erro)}</AlertDescription></Alert>;
  if (vazio) return <p className="text-sm text-muted-foreground">Nada registrado neste período.</p>;
  return null;
}

function CartaoResumo() {
  const [dias, setDias] = useState(String(DIAS_AUDITORIA_PADRAO));
  const erro = validarDiasAuditoria(dias);
  const q = useResumoAuditoria(dias, true);
  const linhas = q.data ?? [];
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Resumo por tabela e ação</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="space-y-1">
          <Label htmlFor="aud-res-dias">Período (dias)</Label>
          <Input id="aud-res-dias" className="w-32" inputMode="numeric" value={dias} onChange={(e) => setDias(e.target.value)} aria-invalid={!!erro} />
          {erro && <p className="text-xs text-destructive">{erro}</p>}
        </div>
        {!erro && <Estado carregando={q.isLoading} erro={q.error} vazio={!q.isLoading && !q.error && linhas.length === 0} />}
        {linhas.length > 0 && (
          <Table>
            <TableHeader><TableRow><TableHead>Tabela</TableHead><TableHead>Ação</TableHead><TableHead className="text-right">Registros</TableHead></TableRow></TableHeader>
            <TableBody>
              {linhas.slice(0, 50).map((l) => (
                <TableRow key={`${l.tbl}-${l.action}`}>
                  <TableCell>{l.tbl}</TableCell><TableCell>{descreverAcaoAuditoria(l.action)}</TableCell>
                  <TableCell className="text-right">{Number(l.cnt).toLocaleString('pt-BR')}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
        {linhas.length > 50 && <p className="text-xs text-muted-foreground">Mostrando as 50 combinações mais frequentes de {linhas.length}.</p>}
      </CardContent>
    </Card>
  );
}

function CartaoAcessos() {
  const [f, setF] = useState({ dias: String(DIAS_AUDITORIA_PADRAO), entidade: '', limite: String(LIMITE_AUDITORIA_PADRAO), somenteMeus: true });
  const erroDias = validarDiasAuditoria(f.dias);
  const erroLimite = validarQuantidade(f.limite, LIMITE_AUDITORIA_MAXIMO, 'Linhas');
  const erroEntidade = f.entidade.trim() ? validarTabelaAuditoria(f.entidade) : null;
  const erro = erroDias ?? erroLimite ?? erroEntidade;
  const q = useLogDeAcessos(f, true);
  const linhas = q.data ?? [];
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Quem acessou ou alterou dados</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="aud-ac-dias">Período (dias)</Label>
            <Input id="aud-ac-dias" className="w-28" inputMode="numeric" value={f.dias} onChange={(e) => setF({ ...f, dias: e.target.value })} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="aud-ac-ent">Tabela (opcional)</Label>
            <Input id="aud-ac-ent" className="w-44" placeholder="ex.: companies" value={f.entidade} onChange={(e) => setF({ ...f, entidade: e.target.value })} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="aud-ac-lim">Linhas</Label>
            <Input id="aud-ac-lim" className="w-24" inputMode="numeric" value={f.limite} onChange={(e) => setF({ ...f, limite: e.target.value })} />
          </div>
          <div className="flex items-center gap-2 pb-2">
            <Switch id="aud-ac-meus" checked={f.somenteMeus} onCheckedChange={(c) => setF({ ...f, somenteMeus: c })} />
            <Label htmlFor="aud-ac-meus">Somente as minhas ações</Label>
          </div>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        {!erro && <Estado carregando={q.isLoading} erro={q.error} vazio={!q.isLoading && !q.error && linhas.length === 0} />}
        {linhas.length > 0 && (
          <div className="overflow-x-auto">
            <Table>
              <TableHeader>
                <TableRow><TableHead>Quando</TableHead><TableHead>Quem</TableHead><TableHead>Ação</TableHead><TableHead>Onde</TableHead><TableHead>Registro</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {linhas.map((l) => (
                  <TableRow key={l.log_id}>
                    <TableCell className="whitespace-nowrap">{fmt(l.created_at)}</TableCell>
                    <TableCell>{l.user_name ?? 'Sistema'}</TableCell>
                    <TableCell><Badge variant="outline">{descreverAcaoAuditoria(l.action)}</Badge></TableCell>
                    <TableCell>{l.entity_type}</TableCell>
                    <TableCell>{l.entity_name ?? l.entity_id}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>
        )}
      </CardContent>
    </Card>
  );
}

function CartaoHistorico() {
  const [tabela, setTabela] = useState('companies');
  const [registro, setRegistro] = useState('');
  const [consulta, setConsulta] = useState<ConsultaHistorico | null>(null);
  const erro = validarTabelaAuditoria(tabela) ?? validarRegistroAuditoria(registro);
  const q = useHistoricoDoRegistro(consulta);
  const linhas = q.data ?? [];
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Histórico de um registro</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">Mostra o que mudou, quando e por quem, em um cadastro específico (use a tabela e o identificador do registro).</p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="aud-h-tab">Tabela</Label>
            <Input id="aud-h-tab" className="w-44" value={tabela} onChange={(e) => setTabela(e.target.value)} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="aud-h-reg">Identificador do registro</Label>
            <Input id="aud-h-reg" className="w-80" value={registro} onChange={(e) => setRegistro(e.target.value)} />
          </div>
          <Button size="sm" disabled={!!erro} onClick={() => setConsulta({ tabela, registro })}><Search className="mr-1 h-4 w-4" />Consultar</Button>
        </div>
        {registro && erro && <p className="text-xs text-destructive">{erro}</p>}
        {consulta && <Estado carregando={q.isLoading} erro={q.error} vazio={!q.isLoading && !q.error && linhas.length === 0} />}
        {linhas.length > 0 && (
          <ul className="space-y-2">
            {linhas.map((l) => {
              const campos = camposAlterados(l.old_data, l.new_data);
              return (
                <li key={l.audit_id} className="rounded-md border p-2 text-sm">
                  <div className="flex flex-wrap items-center gap-2">
                    <Badge variant="outline">{descreverAcaoAuditoria(l.action)}</Badge>
                    <span>{fmt(l.created_at)}</span><span className="text-muted-foreground">por {l.user_name ?? 'Sistema'}</span>
                  </div>
                  {campos.length > 0 && <p className="mt-1 text-xs text-muted-foreground">Campos alterados: {campos.join(', ')}</p>}
                </li>
              );
            })}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}

export function PainelAuditoria() {
  return (
    <div className="space-y-4">
      <CartaoResumo />
      <CartaoAcessos />
      <CartaoHistorico />
    </div>
  );
}
