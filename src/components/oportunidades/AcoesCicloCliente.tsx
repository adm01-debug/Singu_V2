import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ConfirmarAcaoDialog } from '@/components/oportunidades/ConfirmarAcaoDialog';
import {
  useAvancarLead,
  useReativarEmpresa,
  useRegistrarCompra,
  type EmpresaCiclo,
} from '@/hooks/useCicloCliente';
import {
  ROTULO_STATUS_LEAD,
  STATUS_LEAD,
  avancoLeadExigeConfirmacao,
  ehStatusLead,
  parseValorBR,
  validarAvancoLead,
  validarCompra,
  validarReativacao,
  type StatusLead,
} from '@/hooks/oportunidadesRegras';

const moeda = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });

function Erros({ itens }: { itens: string[] }) {
  if (itens.length === 0) return null;
  return (
    <ul role="alert" className="list-disc space-y-0.5 pl-5 text-sm text-destructive">
      {itens.map((e) => (
        <li key={e}>{e}</li>
      ))}
    </ul>
  );
}

export function AvancarLeadCard({ empresa }: { empresa: EmpresaCiclo }) {
  const avancar = useAvancarLead();
  const [novo, setNovo] = useState('');
  const [erros, setErros] = useState<string[]>([]);
  const [confirmando, setConfirmando] = useState(false);

  const executar = () => {
    avancar.mutate(
      { companyId: empresa.id, statusAtual: empresa.lead_status, novoStatus: novo },
      {
        onSuccess: () => setNovo(''),
        onSettled: () => setConfirmando(false),
      },
    );
  };

  const aoClicar = () => {
    const problemas = validarAvancoLead(empresa.lead_status, novo);
    setErros(problemas);
    if (problemas.length > 0) return;
    if (avancoLeadExigeConfirmacao(novo)) setConfirmando(true);
    else executar();
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Avançar status do lead</CardTitle>
        <CardDescription>A mudança fica registrada no histórico de interações da empresa.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Select value={novo} onValueChange={setNovo} disabled={avancar.isPending}>
          <SelectTrigger aria-label="Novo status do lead">
            <SelectValue placeholder="Escolha o novo status" />
          </SelectTrigger>
          <SelectContent>
            {STATUS_LEAD.map((s) => (
              <SelectItem key={s} value={s} disabled={s === empresa.lead_status}>
                {ROTULO_STATUS_LEAD[s]}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
        <Erros itens={erros} />
        <Button onClick={aoClicar} disabled={avancar.isPending || !novo}>
          Atualizar status
        </Button>
      </CardContent>
      <ConfirmarAcaoDialog
        aberto={confirmando}
        titulo={`Marcar ${empresa.nome_crm} como ${ehStatusLead(novo) ? ROTULO_STATUS_LEAD[novo as StatusLead] : novo}?`}
        descricao="Essa mudança altera a classificação da empresa na carteira e aparece no histórico de interações."
        processando={avancar.isPending}
        onConfirmar={executar}
        onCancelar={() => setConfirmando(false)}
      />
    </Card>
  );
}

export function ReativarEmpresaCard({ empresa }: { empresa: EmpresaCiclo }) {
  const reativar = useReativarEmpresa();
  const [notas, setNotas] = useState('');
  const [erros, setErros] = useState<string[]>([]);
  const [confirmando, setConfirmando] = useState(false);

  const aoClicar = () => {
    const problemas = validarReativacao(empresa.lead_status, notas);
    setErros(problemas);
    if (problemas.length === 0) setConfirmando(true);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Marcar como reativado</CardTitle>
        <CardDescription>
          Use quando um cliente parado voltou a comprar ou responder. Muda o status para "reativado" e registra uma
          nota no histórico.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <div className="space-y-1.5">
          <Label htmlFor="reativacao-notas">Como foi a reativação</Label>
          <Textarea
            id="reativacao-notas"
            rows={3}
            value={notas}
            disabled={reativar.isPending}
            onChange={(e) => setNotas(e.target.value)}
          />
        </div>
        <Erros itens={erros} />
        <Button onClick={aoClicar} disabled={reativar.isPending}>
          Marcar como reativado
        </Button>
      </CardContent>
      <ConfirmarAcaoDialog
        aberto={confirmando}
        titulo={`Reativar ${empresa.nome_crm}?`}
        descricao="O status da empresa passa para reativado e uma nota é gravada no histórico."
        processando={reativar.isPending}
        onConfirmar={() =>
          reativar.mutate(
            { companyId: empresa.id, statusAtual: empresa.lead_status, notas },
            {
              onSuccess: () => setNotas(''),
              onSettled: () => setConfirmando(false),
            },
          )
        }
        onCancelar={() => setConfirmando(false)}
      />
    </Card>
  );
}

export function RegistrarCompraCard({ empresa }: { empresa: EmpresaCiclo }) {
  const registrar = useRegistrarCompra();
  const [valor, setValor] = useState('');
  const [ticket, setTicket] = useState('');
  const [erros, setErros] = useState<string[]>([]);
  const [confirmando, setConfirmando] = useState(false);

  const valorNum = parseValorBR(valor);
  const ticketNum = ticket.trim() === '' ? null : parseValorBR(ticket);
  const semRegistro = empresa.registrosCliente === 0;

  const aoClicar = () => {
    const problemas = validarCompra({ valor: valorNum, ticket: ticketNum });
    setErros(problemas);
    if (problemas.length === 0) setConfirmando(true);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Registrar compra</CardTitle>
        <CardDescription>
          Soma a compra ao total do cliente, conta mais um pedido e marca o cliente como ativado. Cada registro é
          acumulativo: não registre a mesma compra duas vezes.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {semRegistro && (
          <p role="alert" className="text-sm text-destructive">
            Essa empresa ainda não tem registro de cliente; a compra não seria contabilizada.
          </p>
        )}
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="compra-valor">Valor da compra (R$)</Label>
            <Input
              id="compra-valor"
              inputMode="decimal"
              placeholder="0,00"
              value={valor}
              disabled={registrar.isPending || semRegistro}
              onChange={(e) => setValor(e.target.value)}
            />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="compra-ticket">Ticket médio (R$, opcional)</Label>
            <Input
              id="compra-ticket"
              inputMode="decimal"
              placeholder="Vazio = calcular automaticamente"
              value={ticket}
              disabled={registrar.isPending || semRegistro}
              onChange={(e) => setTicket(e.target.value)}
            />
          </div>
        </div>
        <Erros itens={erros} />
        <Button onClick={aoClicar} disabled={registrar.isPending || semRegistro}>
          Registrar compra
        </Button>
      </CardContent>
      <ConfirmarAcaoDialog
        aberto={confirmando}
        titulo={`Registrar compra de ${Number.isFinite(valorNum) ? moeda.format(valorNum) : ''}?`}
        descricao={`O valor será somado ao total de ${empresa.nome_crm} e não poderá ser desfeito por esta tela.`}
        processando={registrar.isPending}
        onConfirmar={() =>
          registrar.mutate(
            { companyId: empresa.id, valor: valorNum, ticket: ticketNum, registrosCliente: empresa.registrosCliente },
            {
              onSuccess: () => {
                setValor('');
                setTicket('');
              },
              onSettled: () => setConfirmando(false),
            },
          )
        }
        onCancelar={() => setConfirmando(false)}
      />
    </Card>
  );
}
