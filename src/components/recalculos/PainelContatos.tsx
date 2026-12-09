import { useState } from 'react';
import { Loader2, Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { ConfirmarRotina } from '@/components/recalculos/ConfirmarRotina';
import { SeletorBusca } from '@/components/recalculos/SeletorBusca';
import { DIAS_INATIVO_PADRAO, rotuloEtapa, validarDiasInativo } from '@/hooks/recalculos.regras';
import type { OpcaoBusca } from '@/hooks/useRecalculos';
import {
  useBuscaContatos, useContatosInativos, useDefinirEtapaRelacionamento, useGerarAlertasDeSaude, usePreviaEtapa,
} from '@/hooks/useRecalculosContatos';

function CardInativos() {
  const [dias, setDias] = useState(String(DIAS_INATIVO_PADRAO));
  const [aplicado, setAplicado] = useState<number | null>(null);
  const consulta = useContatosInativos(aplicado);
  const erro = validarDiasInativo(dias);

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Contatos sem interação</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">Lista (só leitura, até 500) os contatos sem nenhuma interação registrada nos últimos dias informados.</p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="dias-inativo">Dias sem interação</Label>
            <Input id="dias-inativo" className="w-32" inputMode="numeric" value={dias} onChange={(e) => setDias(e.target.value)} aria-invalid={!!erro} />
          </div>
          <Button size="sm" disabled={!!erro || consulta.isFetching} onClick={() => { setAplicado(Number(dias)); }}>
            {consulta.isFetching ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Search className="mr-1 h-4 w-4" />}Buscar contatos
          </Button>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        {consulta.isError && <p className="text-sm text-destructive">Não foi possível consultar os contatos inativos agora.</p>}
        {consulta.data && <ResultadoRotina nome="contatos-inativos" resultado={consulta.data.resultado} ms={consulta.data.ms} />}
      </CardContent>
    </Card>
  );
}

function CardAlertasSaude() {
  const gerar = useGerarAlertasDeSaude();
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Alertas de saúde dos contatos</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Cria alertas para os seus contatos: sem contato há mais de 15 dias (prospects, leads, oportunidades e negociações), risco de churn
          (cliente com score abaixo de 40) e promotores sem contato há 30 dias. Não duplica alertas que já estão abertos.
        </p>
        <ConfirmarRotina
          rotulo="Gerar alertas" titulo="Gerar alertas de saúde?" pendente={gerar.isPending}
          descricao="Serão criados alertas novos para os seus contatos que se encaixam nas regras. Eles aparecem na central de alertas e podem ser resolvidos depois."
          onConfirmar={() => gerar.mutate()}
        />
        {gerar.data && (
          <p className="text-sm">
            Alertas abertos: <strong>{gerar.data.antes}</strong> antes, <strong>{gerar.data.depois}</strong> depois
            ({gerar.data.novos} novo(s)).
          </p>
        )}
      </CardContent>
    </Card>
  );
}

function CardEtapa() {
  const [termo, setTermo] = useState('');
  const [contato, setContato] = useState<OpcaoBusca | null>(null);
  const busca = useBuscaContatos(termo);
  const previa = usePreviaEtapa(contato?.id ?? '');
  const definir = useDefinirEtapaRelacionamento();

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Etapa do relacionamento</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Define a etapa do contato pela regra: com compra, score 80+ vira promotor, 70+ cliente fiel, senão cliente; sem compra, 60+ negociação,
          40+ oportunidade, 20+ lead qualificado, acima de 0 prospect. Contato sem score fica como desconhecido.
        </p>
        <SeletorBusca
          id="busca-contato-etapa" rotulo="Contato da sua carteira" placeholder="Digite ao menos 2 letras do nome"
          termo={termo} onTermo={setTermo} opcoes={busca.data ?? []} carregando={busca.isFetching} erro={busca.isError}
          selecionado={contato} onEscolher={setContato}
        />
        {contato && previa.isLoading && <p className="text-sm text-muted-foreground">Calculando a etapa prevista...</p>}
        {contato && previa.isError && <p className="text-sm text-destructive">Não foi possível ler os dados do contato.</p>}
        {contato && previa.data && (
          <p className="text-sm">
            Etapa atual: <strong>{rotuloEtapa(previa.data.atual)}</strong> · score {previa.data.score ?? 'sem score'} ·{' '}
            {previa.data.temCompra ? 'com compra' : 'sem compra'} · pela regra ficará <strong>{rotuloEtapa(previa.data.prevista)}</strong>.
          </p>
        )}
        <ConfirmarRotina
          rotulo="Definir etapa" titulo="Substituir a etapa do contato?" pendente={definir.isPending} desabilitado={!contato}
          descricao={`A etapa atual de ${contato?.rotulo ?? 'este contato'} será substituída pela calculada pela regra, mesmo que tenha sido ajustada à mão.`}
          onConfirmar={() => { if (contato) definir.mutate(contato.id); }}
        />
      </CardContent>
    </Card>
  );
}

export function PainelContatos() {
  return (
    <div className="space-y-4">
      <CardInativos />
      <CardAlertasSaude />
      <CardEtapa />
    </div>
  );
}
