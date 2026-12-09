import { useState } from 'react';
import { MapPinned } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { ConfirmacaoDialog } from '@/components/carteira-lote/ConfirmacaoDialog';
import { EmpresaPicker } from '@/components/carteira-lote/EmpresaPicker';
import { useAuth } from '@/hooks/useAuth';
import { avaliarAtribuicaoTerritorio } from '@/hooks/carteiraLoteRegras';
import type { EmpresaLite } from '@/hooks/useCarteiraLote';
import {
  useAtribuirTerritorio,
  useEnderecosEmpresa,
  useSugestaoTerritorioPorUf,
  useTerritorios,
} from '@/hooks/useCarteiraEstrutura';

/** Mostra qual território cobre a empresa e, se estiver claro, passa a empresa ao responsável dele. */
export function TerritorioCard() {
  const { user } = useAuth();
  const [empresa, setEmpresa] = useState<EmpresaLite | null>(null);
  const [confirmando, setConfirmando] = useState(false);
  const empresaId = empresa?.id ?? null;
  const { data: territorios = [], isLoading: carregandoTerritorios, isError: erroTerritorios } = useTerritorios();
  const { data: enderecos = [], isLoading: carregandoEnderecos } = useEnderecosEmpresa(empresaId);
  const { data: sugestaoUfId } = useSugestaoTerritorioPorUf(empresaId);
  const atribuir = useAtribuirTerritorio();

  const avaliacao = empresa ? avaliarAtribuicaoTerritorio(enderecos, territorios, user?.id) : null;
  const sugestaoUf = territorios.find((t) => t.id === sugestaoUfId);

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><MapPinned className="h-4 w-4" /> Atribuir ao território</CardTitle>
        <CardDescription>
          Pelo estado ou cidade do endereço, a empresa passa para o responsável do território. Depois disso ela deixa de
          estar na sua carteira, a menos que você seja o responsável.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <EmpresaPicker rotulo="Empresa" valor={empresa} onChange={setEmpresa} disabled={atribuir.isPending} />
        {empresa && (carregandoTerritorios || carregandoEnderecos) && <Skeleton className="h-16" />}
        {erroTerritorios && <p className="text-sm text-destructive">Erro ao carregar os territórios.</p>}
        {empresa && avaliacao && !carregandoEnderecos && !carregandoTerritorios && (
          <div className="space-y-2 text-sm">
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-muted-foreground">Endereços:</span>
              {enderecos.length === 0 && <Badge variant="outline">nenhum cadastrado</Badge>}
              {enderecos.map((e, i) => (
                <Badge key={`${e.estado}-${e.cidade}-${i}`} variant="secondary">
                  {[e.cidade, e.estado].filter(Boolean).join(' / ') || 'sem dados'}
                </Badge>
              ))}
            </div>
            {sugestaoUf && (
              <p className="text-muted-foreground">Território que cobre a UF: <strong className="text-foreground">{sugestaoUf.name}</strong></p>
            )}
            {avaliacao.territorio && (
              <p>Território compatível: <strong>{avaliacao.territorio.name}</strong></p>
            )}
            {avaliacao.motivo && (
              <Alert><AlertDescription>{avaliacao.motivo}</AlertDescription></Alert>
            )}
          </div>
        )}
        <Button type="button" disabled={!avaliacao?.podeAtribuir || atribuir.isPending} onClick={() => setConfirmando(true)}>
          Atribuir ao responsável do território
        </Button>
      </CardContent>
      <ConfirmacaoDialog aberto={confirmando} onFechar={() => setConfirmando(false)} pendente={atribuir.isPending}
        titulo="Atribuir ao território?"
        descricao={
          <p>
            <strong>{empresa?.nome_crm}</strong> passará para o responsável do território{' '}
            <strong>{avaliacao?.territorio?.name}</strong> e sairá da sua carteira.
          </p>
        }
        textoConfirmar="Atribuir"
        onConfirmar={() =>
          atribuir.mutate(empresaId, {
            onSuccess: () => { setConfirmando(false); setEmpresa(null); },
            onError: () => setConfirmando(false),
          })
        } />
    </Card>
  );
}
