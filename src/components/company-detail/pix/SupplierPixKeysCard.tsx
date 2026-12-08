import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Ban, CheckCircle2, KeyRound, Loader2, Plus, ShieldAlert, Video } from 'lucide-react';
import { Badge, type BadgeProps } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { EmptyState } from '@/components/ui/empty-state';
import { useActionToast } from '@/hooks/useActionToast';
import {
  abrirGravacaoPix,
  mensagemDeErroPix,
  motivoParaNaoValidar,
  ROTULO_PLATAFORMA,
  ROTULO_STATUS,
  ROTULO_TIPO,
  useBloquearChavePix,
  useCadastrarChavePix,
  useChavesPix,
  useRegistrarGravacaoPix,
  useValidarChavePix,
  type ChavePix,
  type FichaChavesPix,
} from '@/hooks/useChavesPix';
import { DialogBloquearChave, DialogCadastrarChave, DialogRegistrarGravacao } from './SupplierPixDialogs';

const VARIANTE_STATUS: Record<string, BadgeProps['variant']> = {
  cadastrada: 'warning',
  em_validacao: 'info',
  validada: 'success',
  bloqueada: 'destructive',
};

const ROTULO_ACAO: Record<string, string> = {
  cadastrada: 'Chave cadastrada',
  gravacao_registrada: 'Gravação da videochamada registrada',
  validada: 'Chave validada',
  bloqueada: 'Chave bloqueada',
};

const dataHora = (iso: string | null) => (iso ? format(new Date(iso), "dd/MM/yyyy 'às' HH:mm", { locale: ptBR }) : '—');

interface Props {
  companyId: string;
  cnpjFornecedor: string;
}

/** Ficha do fornecedor → Chave PIX (RB-015). Cadastro, gravação, validação, bloqueio e histórico. */
export function SupplierPixKeysCard({ companyId, cnpjFornecedor }: Props) {
  const { data, isLoading, error } = useChavesPix(companyId);
  const [cadastroAberto, setCadastroAberto] = useState(false);
  const [gravacaoDe, setGravacaoDe] = useState<string | null>(null);
  const [bloqueioDe, setBloqueioDe] = useState<string | null>(null);
  const aviso = useActionToast();
  const cadastrar = useCadastrarChavePix(companyId);
  const gravar = useRegistrarGravacaoPix(companyId);
  const validar = useValidarChavePix(companyId);
  const bloquear = useBloquearChavePix(companyId);

  if (isLoading) {
    return <Card><CardContent className="flex items-center gap-2 py-8 text-sm text-muted-foreground"><Loader2 className="h-4 w-4 animate-spin" />Carregando chaves PIX…</CardContent></Card>;
  }
  if (error || !data) {
    return <Card><CardContent className="py-8 text-sm text-destructive">{mensagemDeErroPix(error)}</CardContent></Card>;
  }
  if (!data.pode_ler) {
    return (
      <Card><CardContent className="flex items-center gap-2 py-8 text-sm text-muted-foreground">
        <ShieldAlert className="h-4 w-4" />A chave PIX do fornecedor só aparece para Compras, Financeiro e administradores.
      </CardContent></Card>
    );
  }

  const falhou = (titulo: string) => (e: unknown) => aviso.error(titulo, mensagemDeErroPix(e));

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0">
          <CardTitle className="flex items-center gap-2 text-base"><KeyRound className="h-4 w-4" />Chaves PIX</CardTitle>
          {data.pode_cadastrar && (
            <Button size="sm" onClick={() => setCadastroAberto(true)}><Plus className="mr-1 h-4 w-4" />Cadastrar / trocar chave</Button>
          )}
        </CardHeader>
        <CardContent className="space-y-3">
          {data.chaves.length === 0 ? (
            <EmptyState
              icon={KeyRound}
              title="Nenhuma chave PIX cadastrada"
              description="O Financeiro só paga por PIX na chave validada deste fornecedor."
            />
          ) : (
            data.chaves.map((chave) => (
              <LinhaChave
                key={chave.id}
                chave={chave}
                ficha={data}
                ocupado={validar.isPending || bloquear.isPending}
                aoRegistrarGravacao={() => setGravacaoDe(chave.id)}
                aoBloquear={() => setBloqueioDe(chave.id)}
                aoValidar={() => validar.mutate(chave.id, {
                  onSuccess: () => aviso.success('Chave validada', 'O Financeiro passa a pagar nesta chave.'),
                  onError: falhou('Não validou'),
                })}
                aoErroArquivo={falhou('Não abriu a gravação')}
              />
            ))
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Histórico das chaves</CardTitle></CardHeader>
        <CardContent>
          {data.historico.length === 0 ? (
            <p className="text-sm text-muted-foreground">Sem movimentação.</p>
          ) : (
            <ul className="space-y-2 text-sm">
              {data.historico.map((h) => {
                const chave = data.chaves.find((c) => c.id === h.pix_account_id);
                const motivo = typeof h.detalhes.motivo === 'string' ? h.detalhes.motivo : null;
                return (
                  <li key={String(h.id)} className="flex flex-wrap gap-x-2 border-b border-border pb-2 last:border-0">
                    <span className="text-muted-foreground">{dataHora(h.feito_em)}</span>
                    <span className="font-medium">{ROTULO_ACAO[h.acao] ?? h.acao}</span>
                    {chave && <span className="text-muted-foreground">({ROTULO_TIPO[chave.pix_tipo] ?? chave.pix_tipo}: {chave.pix_chave})</span>}
                    {motivo && <span className="text-muted-foreground">— {motivo}</span>}
                  </li>
                );
              })}
            </ul>
          )}
        </CardContent>
      </Card>

      {cadastroAberto && (
        <DialogCadastrarChave
          aberto
          cnpjFornecedor={cnpjFornecedor}
          salvando={cadastrar.isPending}
          aoFechar={() => setCadastroAberto(false)}
          aoSalvar={(nova) => cadastrar.mutate(nova, {
            onSuccess: () => { setCadastroAberto(false); aviso.success('Chave cadastrada', 'Espera de 24 h e videochamada gravada antes de validar.'); },
            onError: falhou('Não cadastrou'),
          })}
        />
      )}
      {gravacaoDe && (
        <DialogRegistrarGravacao
          pixId={gravacaoDe}
          salvando={gravar.isPending}
          aoFechar={() => setGravacaoDe(null)}
          aoSalvar={(g) => gravar.mutate(g, {
            onSuccess: () => { setGravacaoDe(null); aviso.success('Gravação registrada', 'Falta a validação do Financeiro.'); },
            onError: falhou('Não registrou a gravação'),
          })}
        />
      )}
      {bloqueioDe && (
        <DialogBloquearChave
          pixId={bloqueioDe}
          salvando={bloquear.isPending}
          aoFechar={() => setBloqueioDe(null)}
          aoSalvar={(pixId, motivo) => bloquear.mutate({ pixId, motivo }, {
            onSuccess: () => { setBloqueioDe(null); aviso.success('Chave bloqueada'); },
            onError: falhou('Não bloqueou'),
          })}
        />
      )}
    </div>
  );
}

interface LinhaProps {
  chave: ChavePix;
  ficha: FichaChavesPix;
  ocupado: boolean;
  aoRegistrarGravacao: () => void;
  aoValidar: () => void;
  aoBloquear: () => void;
  aoErroArquivo: (e: unknown) => void;
}

function LinhaChave({ chave, ficha, ocupado, aoRegistrarGravacao, aoValidar, aoBloquear, aoErroArquivo }: LinhaProps) {
  const impedimento = motivoParaNaoValidar(chave, ficha.usuario_id, new Date(ficha.agora));
  const abrirArquivo = () => {
    if (!chave.gravacao_arquivo) return;
    abrirGravacaoPix(chave.gravacao_arquivo)
      .then((url) => window.open(url, '_blank', 'noopener,noreferrer'))
      .catch(aoErroArquivo);
  };

  return (
    <div className="space-y-2 rounded-md border border-border p-3">
      <div className="flex flex-wrap items-center gap-2">
        <Badge variant={VARIANTE_STATUS[chave.status] ?? 'outline'}>{ROTULO_STATUS[chave.status] ?? chave.status}</Badge>
        <span className="text-sm font-medium">{ROTULO_TIPO[chave.pix_tipo] ?? chave.pix_tipo}: {chave.pix_chave}</span>
        {chave.pix_favorecido && <span className="text-sm text-muted-foreground">— {chave.pix_favorecido}</span>}
      </div>
      <dl className="grid gap-x-4 gap-y-1 text-xs text-muted-foreground sm:grid-cols-2">
        <div>Titular (CNPJ): {chave.titular_documento ?? '—'}</div>
        <div>Cadastrada em {dataHora(chave.created_at)}</div>
        <div>Liberada para validar a partir de {dataHora(chave.liberada_em)}</div>
        {chave.gravacao_registrada_por && (
          <div>
            Videochamada ({ROTULO_PLATAFORMA[chave.gravacao_plataforma ?? ''] ?? chave.gravacao_plataforma}) em {dataHora(chave.gravacao_realizada_em)}
            {chave.gravacao_url && <> · <a className="underline" href={chave.gravacao_url} target="_blank" rel="noopener noreferrer">link</a></>}
            {chave.gravacao_arquivo && <> · <button type="button" className="underline" onClick={abrirArquivo}>arquivo</button></>}
          </div>
        )}
        {chave.validada_em && <div>Validada em {dataHora(chave.validada_em)}</div>}
        {chave.bloqueada_em && <div>Bloqueada em {dataHora(chave.bloqueada_em)}: {chave.motivo_bloqueio}</div>}
      </dl>
      {chave.status !== 'bloqueada' && (
        <div className="flex flex-wrap gap-2">
          {chave.status === 'cadastrada' && ficha.pode_registrar_gravacao && (
            <Button size="sm" variant="outline" onClick={aoRegistrarGravacao}><Video className="mr-1 h-4 w-4" />Registrar videochamada</Button>
          )}
          {chave.status === 'em_validacao' && ficha.pode_validar && (
            <Button size="sm" disabled={ocupado || impedimento !== null} title={impedimento ?? undefined} onClick={aoValidar}>
              <CheckCircle2 className="mr-1 h-4 w-4" />Validar
            </Button>
          )}
          {ficha.pode_cadastrar && (
            <Button size="sm" variant="outline" disabled={ocupado} onClick={aoBloquear}><Ban className="mr-1 h-4 w-4" />Bloquear</Button>
          )}
          {chave.status === 'em_validacao' && ficha.pode_validar && impedimento && (
            <span className="self-center text-xs text-muted-foreground">{impedimento}</span>
          )}
        </div>
      )}
    </div>
  );
}
