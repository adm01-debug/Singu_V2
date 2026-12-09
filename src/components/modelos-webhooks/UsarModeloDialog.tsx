import { useState } from 'react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import {
  LIMITES_MODELO,
  marcadoresPendentes,
  useContatosDaEmpresa,
  useEmpresasDaCarteira,
  useRegistrarInteracaoDoModelo,
  useTextoDoModelo,
  validarRegistroInteracao,
  type ModeloInteracao,
} from '@/hooks/useModelosInteracao';

export type ModoUso = 'copiar' | 'registrar';

interface Props { modelo: ModeloInteracao | null; modo: ModoUso; aoFechar: () => void }

const SEM_CONTATO = '__nenhum__';

export function UsarModeloDialog({ modelo, modo, aoFechar }: Props) {
  const [empresa, setEmpresa] = useState('');
  const [contato, setContato] = useState('');
  const [notas, setNotas] = useState('');
  const [texto, setTexto] = useState<string | null>(null);
  const [tocado, setTocado] = useState(false);
  const empresas = useEmpresasDaCarteira(!!modelo);
  const contatos = useContatosDaEmpresa(modo === 'registrar' ? empresa : '');
  const gerarTexto = useTextoDoModelo();
  const registrar = useRegistrarInteracaoDoModelo(aoFechar);
  const ocupado = gerarTexto.isPending || registrar.isPending;

  const registro = modelo ? { modeloId: modelo.id, tipoModelo: modelo.type, conteudoModelo: modelo.content, companyId: empresa, contactId: contato, notas } : null;
  const erroRegistro = tocado && modo === 'registrar' && registro ? validarRegistroInteracao(registro) : null;
  const pendentes = texto ? marcadoresPendentes(texto) : [];

  const copiar = async () => {
    if (!texto) return;
    try {
      await navigator.clipboard.writeText(texto);
      toast.success('Texto copiado.');
    } catch {
      toast.error('Não foi possível copiar. Selecione o texto e copie manualmente.');
    }
  };

  const confirmar = () => {
    if (!modelo || !registro) return;
    if (modo === 'copiar') {
      gerarTexto.mutate({ modeloId: modelo.id, companyId: empresa }, { onSuccess: setTexto });
      return;
    }
    setTocado(true);
    if (!validarRegistroInteracao(registro)) registrar.mutate(registro);
  };

  return (
    <Dialog open={!!modelo} onOpenChange={(o) => { if (!o && !ocupado) aoFechar(); }}>
      <DialogContent className="max-w-lg">
        <DialogHeader>
          <DialogTitle>{modo === 'copiar' ? 'Copiar texto do modelo' : 'Registrar interação a partir do modelo'}</DialogTitle>
          <DialogDescription>
            {modo === 'copiar'
              ? `O nome da empresa entra no lugar de {{nome_empresa}} e o uso do modelo é contado. Só empresas da sua carteira estão disponíveis.`
              : 'Cria uma interação de saída no histórico da empresa, com o texto do modelo ou com as suas observações.'}
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-3">
          <div className="space-y-1.5">
            <Label htmlFor="uso-empresa">Empresa{modo === 'copiar' ? ' (opcional)' : ''}</Label>
            <Select value={empresa || SEM_CONTATO} onValueChange={(v) => { setEmpresa(v === SEM_CONTATO ? '' : v); setContato(''); setTexto(null); }} disabled={ocupado || empresas.isLoading}>
              <SelectTrigger id="uso-empresa"><SelectValue placeholder={empresas.isLoading ? 'Carregando…' : 'Escolha a empresa'} /></SelectTrigger>
              <SelectContent>
                {modo === 'copiar' && <SelectItem value={SEM_CONTATO}>Sem empresa</SelectItem>}
                {(empresas.data ?? []).map((e) => <SelectItem key={e.id} value={e.id}>{e.nome_fantasia || e.nome_crm}</SelectItem>)}
              </SelectContent>
            </Select>
            {empresas.isError && <p role="alert" className="text-sm text-destructive">Não foi possível carregar suas empresas.</p>}
            {empresas.isSuccess && empresas.data.length === 0 && <p className="text-sm text-muted-foreground">Você não tem empresas na carteira.</p>}
          </div>

          {modo === 'registrar' && (
            <>
              <div className="space-y-1.5">
                <Label htmlFor="uso-contato">Contato (opcional)</Label>
                <Select value={contato || SEM_CONTATO} onValueChange={(v) => setContato(v === SEM_CONTATO ? '' : v)} disabled={ocupado || !empresa || contatos.isLoading}>
                  <SelectTrigger id="uso-contato"><SelectValue placeholder={empresa ? 'Sem contato' : 'Escolha a empresa primeiro'} /></SelectTrigger>
                  <SelectContent>
                    <SelectItem value={SEM_CONTATO}>Sem contato</SelectItem>
                    {(contatos.data ?? []).map((c) => <SelectItem key={c.id} value={c.id}>{c.full_name || 'Sem nome'}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="uso-notas">Observações (opcional)</Label>
                <Textarea id="uso-notas" rows={4} value={notas} maxLength={LIMITES_MODELO.conteudo} disabled={ocupado} onChange={(e) => setNotas(e.target.value)} placeholder="Se ficar vazio, vale o texto do modelo." />
              </div>
            </>
          )}

          {texto && (
            <div className="space-y-1.5">
              <Label htmlFor="uso-texto">Texto pronto</Label>
              <Textarea id="uso-texto" readOnly rows={6} value={texto} />
              {pendentes.length > 0 && (
                <p className="text-sm text-muted-foreground">Falta preencher à mão: {pendentes.join(', ')}.</p>
              )}
            </div>
          )}
          {erroRegistro && <p role="alert" className="text-sm text-destructive">{erroRegistro}</p>}
        </div>
        <DialogFooter>
          <Button type="button" variant="outline" onClick={aoFechar} disabled={ocupado}>Fechar</Button>
          {texto && <Button type="button" variant="secondary" onClick={() => void copiar()}>Copiar</Button>}
          {/* Cada geração conta um uso no banco: depois de pronto o texto, só gera de novo se a empresa mudar. */}
          <Button type="button" onClick={confirmar} disabled={ocupado || (modo === 'copiar' && !!texto)}>
            {ocupado ? 'Aguarde…' : modo === 'copiar' ? 'Gerar texto' : 'Registrar interação'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
