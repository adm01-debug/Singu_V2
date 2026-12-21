import { useMemo, useState } from 'react';
import { Loader2, Upload } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Textarea } from '@/components/ui/textarea';
import { Button } from '@/components/ui/button';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { useSalvarApelidosLote } from '@/hooks/useQualidadeCadastro';
import { lerApelidosParaImportacao } from '@/hooks/qualidadeCadastro.regras';

export function ImportarApelidosCard() {
  const salvarLote = useSalvarApelidosLote();
  const [texto, setTexto] = useState('');
  const [confirmando, setConfirmando] = useState(false);
  const [resultado, setResultado] = useState<{ recebidos: number; atualizados: number } | null>(null);

  const leitura = useMemo(() => lerApelidosParaImportacao(texto), [texto]);
  const podeEnviar = leitura.itens.length > 0 && leitura.erros.length === 0 && !salvarLote.isPending;

  const enviar = () => {
    setConfirmando(false);
    salvarLote.mutate(leitura.itens, {
      onSuccess: (r) => {
        setResultado(r);
        setTexto('');
      },
    });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Importar apelidos por planilha</CardTitle>
        <CardDescription>
          Uma linha por contato, no formato "código do contato;apelido". O código é o UUID do cadastro do contato
          (coluna id da tabela de contatos).
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Textarea
          rows={6}
          value={texto}
          disabled={salvarLote.isPending}
          onChange={(e) => setTexto(e.target.value)}
          placeholder={'3f1c2b9e-0a4d-4f7b-9c1e-2d8a6b5c4d3e;Zé\n8a7b6c5d-1e2f-4a3b-9c8d-7e6f5a4b3c2d;Dona Maria'}
          aria-label="Linhas de apelidos por contato"
        />
        {texto.trim() !== '' && (
          <p className="text-sm text-muted-foreground">{leitura.itens.length} linha(s) válida(s).</p>
        )}
        {leitura.erros.length > 0 && (
          <ul className="list-disc pl-5 text-sm text-destructive">
            {leitura.erros.slice(0, 5).map((e) => (
              <li key={e}>{e}</li>
            ))}
            {leitura.erros.length > 5 && <li>e mais {leitura.erros.length - 5} problema(s).</li>}
          </ul>
        )}
        <Button disabled={!podeEnviar} onClick={() => setConfirmando(true)}>
          {salvarLote.isPending ? <Loader2 className="mr-2 h-4 w-4 animate-spin" /> : <Upload className="mr-2 h-4 w-4" />}
          Importar
        </Button>
        {resultado && (
          <p className="text-sm">
            Recebidos {resultado.recebidos}: {resultado.atualizados} atualizados
            {resultado.atualizados < resultado.recebidos
              ? `, ${resultado.recebidos - resultado.atualizados} não encontrados`
              : ''}
            .
          </p>
        )}
      </CardContent>
      <AlertDialog open={confirmando} onOpenChange={setConfirmando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Importar {leitura.itens.length} apelidos?</AlertDialogTitle>
            <AlertDialogDescription>
              Os contatos encontrados passam a usar o apelido informado, substituindo o valor anterior. A ação grava
              direto no cadastro.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={enviar}>Importar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
