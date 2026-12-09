import { useState } from 'react';
import {
  AlertDialog,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { confirmacaoDigitadaOk } from '@/hooks/carteiraLoteRegras';

interface Props {
  aberto: boolean;
  onFechar: () => void;
  titulo: string;
  descricao: React.ReactNode;
  textoConfirmar: string;
  onConfirmar: () => void;
  pendente?: boolean;
  destrutivo?: boolean;
  /** Quando informada, o botão só habilita depois que o usuário digitar exatamente esta frase. */
  fraseDigitada?: string;
}

/** Confirmação antes de ação em lote/destrutiva; opcionalmente exige digitar uma frase. */
export function ConfirmacaoDialog({
  aberto, onFechar, titulo, descricao, textoConfirmar, onConfirmar, pendente = false, destrutivo = false, fraseDigitada,
}: Props) {
  const [digitado, setDigitado] = useState('');
  const liberado = !fraseDigitada || confirmacaoDigitadaOk(digitado, fraseDigitada);

  return (
    <AlertDialog open={aberto} onOpenChange={(aberta) => { if (!aberta && !pendente) { setDigitado(''); onFechar(); } }}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>{titulo}</AlertDialogTitle>
          <AlertDialogDescription asChild><div className="space-y-2 text-sm">{descricao}</div></AlertDialogDescription>
        </AlertDialogHeader>
        {fraseDigitada && (
          <div className="space-y-1.5">
            <Label htmlFor="frase-confirmacao">Para confirmar, digite <strong>{fraseDigitada}</strong></Label>
            <Input id="frase-confirmacao" autoComplete="off" value={digitado} disabled={pendente}
              onChange={(e) => setDigitado(e.target.value)} />
          </div>
        )}
        <AlertDialogFooter>
          <AlertDialogCancel disabled={pendente}>Cancelar</AlertDialogCancel>
          <Button type="button" variant={destrutivo ? 'destructive' : 'default'} disabled={!liberado || pendente}
            onClick={onConfirmar}>
            {pendente ? 'Processando...' : textoConfirmar}
          </Button>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}
