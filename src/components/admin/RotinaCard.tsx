import { useState } from 'react';
import { Loader2, Play } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { PALAVRA_CONFIRMACAO, confirmouLimpeza, useExecutarRotina, validarInteiro, type AcaoSistema } from '@/hooks/useSistemaAdmin';

interface Parametro { rotulo: string; padrao: string; min: number; max: number }

interface Props {
  titulo: string;
  descricao: string;
  /** Monta a ação a partir do parâmetro numérico (se houver) e da confirmação. */
  montar: (n: number, confirmar: boolean) => AcaoSistema;
  parametro?: Parametro;
  /** Apaga dados sem volta: exige digitar a palavra de confirmação. */
  destrutiva?: boolean;
  rotuloBotao?: string;
}

export function RotinaCard({ titulo, descricao, montar, parametro, destrutiva = false, rotuloBotao = 'Executar' }: Props) {
  const executar = useExecutarRotina();
  const [valor, setValor] = useState(parametro?.padrao ?? '');
  const [palavra, setPalavra] = useState('');
  const [tocado, setTocado] = useState(false);
  const erroParam = parametro && tocado ? validarInteiro(valor, parametro.rotulo, parametro.min, parametro.max) : null;
  const erroConfirma = destrutiva && tocado && !confirmouLimpeza(palavra) ? `Digite ${PALAVRA_CONFIRMACAO} para confirmar.` : null;

  const rodar = () => {
    setTocado(true);
    if (parametro && validarInteiro(valor, parametro.rotulo, parametro.min, parametro.max)) return;
    if (destrutiva && !confirmouLimpeza(palavra)) return;
    executar.mutate(montar(parametro ? Number(valor) : 0, destrutiva), { onSuccess: () => setPalavra('') });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">{titulo}</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">{descricao}</p>
        <div className="flex flex-wrap items-end gap-3">
          {parametro && (
            <div className="space-y-1">
              <Label htmlFor={`p-${titulo}`}>{parametro.rotulo}</Label>
              <Input id={`p-${titulo}`} className="w-32" inputMode="numeric" value={valor} onChange={(e) => setValor(e.target.value)} aria-invalid={!!erroParam} />
            </div>
          )}
          {destrutiva && (
            <div className="space-y-1">
              <Label htmlFor={`c-${titulo}`}>Digite {PALAVRA_CONFIRMACAO} (apaga dados, sem volta)</Label>
              <Input id={`c-${titulo}`} className="w-48" value={palavra} onChange={(e) => setPalavra(e.target.value)} aria-invalid={!!erroConfirma} />
            </div>
          )}
          <Button size="sm" variant={destrutiva ? 'destructive' : 'default'} onClick={rodar} disabled={executar.isPending}>
            {executar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}{rotuloBotao}
          </Button>
        </div>
        {(erroParam || erroConfirma) && <p className="text-xs text-destructive">{erroParam ?? erroConfirma}</p>}
        {executar.data && <ResultadoRotina nome={titulo} resultado={executar.data.resultado} ms={executar.data.ms} />}
      </CardContent>
    </Card>
  );
}
