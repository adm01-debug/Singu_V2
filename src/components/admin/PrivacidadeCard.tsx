import { useState } from 'react';
import { Download, Loader2, ShieldAlert } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { SeletorEmpresasExport } from '@/components/exportacoes/SeletorEmpresasExport';
import { baixarArquivo } from '@/lib/baixarArquivo';
import { nomeArquivoLgpd, validarAnonimizacao, validarEmpresaLgpd } from '@/hooks/sistemaAdmin.regras';
import { useExecutarRotina } from '@/hooks/useSistemaAdmin';
import type { OpcaoBusca } from '@/hooks/useRecalculos';

/** Portabilidade e anonimização de dados (LGPD) de uma empresa, com os contatos e interações dela. */
export function PrivacidadeCard() {
  const exportar = useExecutarRotina();
  const anonimizar = useExecutarRotina();
  const [empresa, setEmpresa] = useState<OpcaoBusca[]>([]);
  const [motivo, setMotivo] = useState('');
  const [palavra, setPalavra] = useState('');
  const [tocado, setTocado] = useState(false);
  const id = empresa[0]?.id ?? '';
  const erroExport = tocado ? validarEmpresaLgpd(id) : null;
  const erroAnon = tocado ? validarAnonimizacao(id, motivo, palavra) : null;

  const baixar = () => {
    setTocado(true);
    if (validarEmpresaLgpd(id)) return;
    exportar.mutate({ acao: 'lgpd_exportar', empresa_id: id }, {
      onSuccess: (r) => baixarArquivo(JSON.stringify(r.resultado, null, 2), nomeArquivoLgpd(id, new Date()), 'application/json'),
    });
  };
  const anonimizarAgora = () => {
    setTocado(true);
    if (validarAnonimizacao(id, motivo, palavra)) return;
    anonimizar.mutate({ acao: 'lgpd_anonimizar', empresa_id: id, motivo: motivo.trim(), confirmar: true }, { onSuccess: () => { setPalavra(''); setMotivo(''); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><ShieldAlert className="h-4 w-4" /> Dados pessoais (LGPD)</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">Baixe todos os dados de uma empresa (portabilidade) ou anonimize-os a pedido do titular. A anonimização apaga nomes, documentos, e-mails e telefones da empresa e dos contatos, troca o texto das interações e não tem volta. Ambas ficam registradas no log de auditoria.</p>
        <SeletorEmpresasExport id="lgpd-empresa" rotulo="Empresa" maximo={1} escolhidas={empresa} onChange={setEmpresa} />
        <div className="flex justify-end">
          <Button size="sm" variant="outline" disabled={exportar.isPending} onClick={baixar}>
            {exportar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Download className="mr-1 h-4 w-4" />}Baixar dados (JSON)
          </Button>
        </div>
        {erroExport && <p role="alert" className="text-xs text-destructive">{erroExport}</p>}
        <div className="grid gap-3 border-t pt-3 sm:grid-cols-2">
          <div className="space-y-1"><Label htmlFor="lgpd-motivo">Motivo da anonimização</Label><Input id="lgpd-motivo" value={motivo} onChange={(e) => setMotivo(e.target.value)} /></div>
          <div className="space-y-1"><Label htmlFor="lgpd-palavra">Digite ANONIMIZAR para confirmar</Label><Input id="lgpd-palavra" value={palavra} onChange={(e) => setPalavra(e.target.value)} /></div>
        </div>
        {erroAnon && !erroExport && <p role="alert" className="text-xs text-destructive">{erroAnon}</p>}
        <div className="flex justify-end"><Button size="sm" variant="destructive" disabled={anonimizar.isPending} onClick={anonimizarAgora}>Anonimizar (sem volta)</Button></div>
        {anonimizar.data && <ResultadoRotina nome="Anonimização LGPD" resultado={anonimizar.data.resultado} ms={anonimizar.data.ms} />}
      </CardContent>
    </Card>
  );
}
