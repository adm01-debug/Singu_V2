import { useState } from 'react';
import { Landmark } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { EmpresaPicker } from '@/components/carteira-lote/EmpresaPicker';
import { TIPOS_COOPERATIVA, type TipoCooperativa } from '@/hooks/carteiraLoteRegras';
import type { EmpresaLite } from '@/hooks/useCarteiraLote';
import { useDefinirHierarquia } from '@/hooks/useEstruturaComercial';

const DICA: Record<TipoCooperativa, string> = {
  CENTRAL: 'Topo da hierarquia: não tem central nem singular acima.',
  SINGULAR: 'Pertence a uma central (obrigatória).',
  PAC: 'Posto de atendimento: pertence a uma singular (obrigatória) e, opcionalmente, a uma central.',
};

/** Define se a empresa é central, singular ou PAC e a quem ela se liga. */
export function HierarquiaCooperativaCard() {
  const [empresa, setEmpresa] = useState<EmpresaLite | null>(null);
  const [tipo, setTipo] = useState<TipoCooperativa>('SINGULAR');
  const [central, setCentral] = useState<EmpresaLite | null>(null);
  const [singular, setSingular] = useState<EmpresaLite | null>(null);
  const definir = useDefinirHierarquia();
  const excluir = empresa ? [empresa.id] : [];

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Landmark className="h-4 w-4" /> Hierarquia de cooperativas</CardTitle>
        <CardDescription>Classifique a empresa e ligue-a à central e à singular. A empresa precisa ser da sua carteira.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <EmpresaPicker rotulo="Empresa" valor={empresa} onChange={setEmpresa} disabled={definir.isPending} />
        <div className="space-y-1.5">
          <Label>Tipo</Label>
          <Select value={tipo} onValueChange={(v) => setTipo(v as TipoCooperativa)} disabled={definir.isPending}>
            <SelectTrigger><SelectValue /></SelectTrigger>
            <SelectContent>
              {TIPOS_COOPERATIVA.map((t) => <SelectItem key={t} value={t}>{t}</SelectItem>)}
            </SelectContent>
          </Select>
          <p className="text-xs text-muted-foreground">{DICA[tipo]}</p>
        </div>
        {tipo !== 'CENTRAL' && (
          <EmpresaPicker rotulo="Central" valor={central} onChange={setCentral} apenasMinhas={false}
            tipoCooperativa="CENTRAL" excluirIds={excluir} disabled={definir.isPending} />
        )}
        {tipo === 'PAC' && (
          <EmpresaPicker rotulo="Singular" valor={singular} onChange={setSingular} apenasMinhas={false}
            tipoCooperativa="SINGULAR" excluirIds={excluir} disabled={definir.isPending} />
        )}
        <Button type="button" disabled={definir.isPending || !empresa}
          onClick={() =>
            definir.mutate(
              { empresaId: empresa?.id ?? null, tipo, centralId: central?.id ?? null, singularId: singular?.id ?? null },
              { onSuccess: () => { setEmpresa(null); setCentral(null); setSingular(null); } },
            )
          }>
          {definir.isPending ? 'Salvando...' : 'Definir hierarquia'}
        </Button>
      </CardContent>
    </Card>
  );
}
