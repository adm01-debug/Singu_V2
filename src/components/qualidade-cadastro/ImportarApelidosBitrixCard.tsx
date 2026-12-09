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
import { useImportarApelidosBitrix, type ResultadoImportacaoBitrix } from '@/hooks/useQualidadeCadastro';
import { lerApelidosBitrix } from '@/hooks/qualidadeCadastro.regras';

export function ImportarApelidosBitrixCard() {
  const importar = useImportarApelidosBitrix();
  const [texto, setTexto] = useState('');
  const [confirmando, setConfirmando] = useState(false);
  const [resultado, setResultado] = useState<ResultadoImportacaoBitrix | null>(null);

  const leitura = useMemo(() => lerApelidosBitrix(texto), [texto]);
  const podeEnviar = leitura.itens.length > 0 && leitura.erros.length === 0 && !importar.isPending;

  const enviar = () => {
    setConfirmando(false);
    importar.mutate(texto, {
      onSuccess: (r) => {
        setResultado(r);
        setTexto('');
      },
    });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Importar apelidos do Bitrix</CardTitle>
        <CardDescription>
          Uma linha por contato, no formato "id do Bitrix;apelido". Só preenche contatos que ainda não têm apelido.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Textarea
          rows={6}
          value={texto}
          disabled={importar.isPending}
          onChange={(e) => setTexto(e.target.value)}
          placeholder={'1234;Zé\n5678;Dona Maria'}
          aria-label="Linhas de apelidos do Bitrix"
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
          {importar.isPending ? <Loader2 className="mr-2 h-4 w-4 animate-spin" /> : <Upload className="mr-2 h-4 w-4" />}
          Importar
        </Button>
        {resultado && (
          <p className="text-sm">
            Recebidos {resultado.recebidos}: {resultado.atualizados} atualizados, {resultado.jaPreenchidos} já tinham
            apelido, {resultado.naoEncontrados} não encontrados.
          </p>
        )}
      </CardContent>
      <AlertDialog open={confirmando} onOpenChange={setConfirmando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Importar {leitura.itens.length} apelidos?</AlertDialogTitle>
            <AlertDialogDescription>
              Contatos que já têm apelido não serão alterados. A ação grava direto no cadastro.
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
