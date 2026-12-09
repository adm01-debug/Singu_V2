import { useState } from 'react';
import { GitMerge } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Label } from '@/components/ui/label';
import { ConfirmacaoDialog } from '@/components/carteira-lote/ConfirmacaoDialog';
import { EmpresaPicker } from '@/components/carteira-lote/EmpresaPicker';
import { FRASE_MESCLAR, cnpjsDivergem } from '@/hooks/carteiraLoteRegras';
import type { EmpresaLite } from '@/hooks/useCarteiraLote';
import { useMesclarEmpresas } from '@/hooks/useCarteiraEstrutura';

/** Mescla de duplicadas: irreversível, exige confirmação digitada. */
export function MesclarEmpresasCard() {
  const [manter, setManter] = useState<EmpresaLite | null>(null);
  const [mesclar, setMesclar] = useState<EmpresaLite | null>(null);
  const [cnpjConfirmado, setCnpjConfirmado] = useState(false);
  const [confirmando, setConfirmando] = useState(false);
  const mutacao = useMesclarEmpresas();

  const divergem = !!manter && !!mesclar && cnpjsDivergem(manter.cnpj, mesclar.cnpj);
  const iguais = !!manter && !!mesclar && manter.id === mesclar.id;
  const pronto = !!manter && !!mesclar && !iguais && (!divergem || cnpjConfirmado);

  const executar = () =>
    mutacao.mutate(
      { manter, mesclar, cnpjDivergenteConfirmado: cnpjConfirmado },
      {
        onSuccess: () => { setConfirmando(false); setManter(null); setMesclar(null); setCnpjConfirmado(false); },
        onError: () => setConfirmando(false),
      },
    );

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><GitMerge className="h-4 w-4" /> Mesclar empresas duplicadas</CardTitle>
        <CardDescription>
          Contatos, interações, clientes e demais vínculos da duplicada passam para a empresa mantida; a duplicada sai da
          lista. As duas precisam estar na sua carteira.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 md:grid-cols-2">
          <EmpresaPicker rotulo="Empresa a manter" valor={manter} onChange={setManter}
            excluirIds={mesclar ? [mesclar.id] : []} disabled={mutacao.isPending} />
          <EmpresaPicker rotulo="Duplicada a mesclar (será removida)" valor={mesclar} onChange={setMesclar}
            excluirIds={manter ? [manter.id] : []} disabled={mutacao.isPending} />
        </div>
        {divergem && (
          <Alert variant="destructive">
            <AlertDescription className="space-y-2">
              <p>Os CNPJs são diferentes ({manter?.cnpj} e {mesclar?.cnpj}). Isso costuma indicar empresas distintas.</p>
              <div className="flex items-center gap-2">
                <Checkbox id="cnpj-divergente" checked={cnpjConfirmado} onCheckedChange={(v) => setCnpjConfirmado(v === true)} />
                <Label htmlFor="cnpj-divergente">Confirmo que são a mesma empresa</Label>
              </div>
            </AlertDescription>
          </Alert>
        )}
        <Button type="button" variant="destructive" disabled={!pronto || mutacao.isPending} onClick={() => setConfirmando(true)}>
          Mesclar empresas
        </Button>
      </CardContent>
      <ConfirmacaoDialog aberto={confirmando} onFechar={() => setConfirmando(false)} destrutivo
        pendente={mutacao.isPending} fraseDigitada={FRASE_MESCLAR}
        titulo="Mesclar empresas? Não tem volta"
        descricao={
          <>
            <p><strong>{mesclar?.nome_crm}</strong> será mesclada em <strong>{manter?.nome_crm}</strong> e deixará de aparecer.</p>
            <p>A operação é irreversível pela tela: os vínculos movidos não voltam sozinhos.</p>
          </>
        }
        textoConfirmar="Mesclar definitivamente" onConfirmar={executar} />
    </Card>
  );
}
