import { Helmet } from 'react-helmet-async';
import { AlertTriangle, Clock, Inbox, Radio, Send, Skull } from 'lucide-react';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { EntradaBarramento } from '@/components/admin/barramento/EntradaBarramento';
import { FilaBarramento } from '@/components/admin/barramento/FilaBarramento';
import { RotasBarramento } from '@/components/admin/barramento/RotasBarramento';
import { fmtData, mensagemDoErro } from '@/components/admin/barramento/barramentoUi';
import { useResumoBarramento } from '@/hooks/useBarramento';

function Kpi({
  icon: Icon, valor, label, alerta,
}: {
  icon: React.ElementType;
  valor: string | number;
  label: string;
  alerta?: boolean;
}) {
  return (
    <Card>
      <CardContent className="flex items-center gap-3 p-4">
        <Icon className={`h-5 w-5 ${alerta ? 'text-destructive' : 'text-muted-foreground'}`} />
        <div className="min-w-0">
          <p className={`text-2xl font-bold ${alerta ? 'text-destructive' : ''}`}>{valor}</p>
          <p className="truncate text-xs text-muted-foreground">{label}</p>
        </div>
      </CardContent>
    </Card>
  );
}

export default function AdminBarramento() {
  const { data: resumo, isLoading, error } = useResumoBarramento();

  const semRota = !isLoading && !error && (resumo?.destinos_ativos ?? 0) === 0;
  const atrasado = (resumo?.atraso_minutos ?? 0) >= 10;

  return (
    <div className="space-y-6 p-4 sm:p-6">
      <Helmet>
        <title>Barramento de Eventos · Admin</title>
      </Helmet>

      <header className="space-y-1">
        <h1 className="flex items-center gap-2 text-2xl font-bold">
          <Radio className="h-6 w-6" /> Barramento de Eventos
        </h1>
        <p className="text-sm text-muted-foreground">
          O que o Singu publica para os outros sistemas e o que recebe deles. Lido e escrito
          só por funções do banco com guarda de admin — as tabelas da fila não têm porta direta.
          {resumo?.medido_em && ` Medido em ${fmtData(resumo.medido_em)}.`}
        </p>
      </header>

      {error && (
        <Alert variant="destructive">
          <AlertTriangle className="h-4 w-4" />
          <AlertTitle>Não foi possível ler o barramento</AlertTitle>
          <AlertDescription>{mensagemDoErro(error)}</AlertDescription>
        </Alert>
      )}

      {semRota && (
        <Alert>
          <AlertTriangle className="h-4 w-4" />
          <AlertTitle>Nenhuma rota ativa</AlertTitle>
          <AlertDescription>
            O Singu está guardando eventos na outbox, mas nenhum destino está ligado: nada sai.
            Cadastre a rota em “Rotas” e confirme com o dono quais tipos cada sistema assina.
          </AlertDescription>
        </Alert>
      )}

      {atrasado && (
        <Alert variant="destructive">
          <Clock className="h-4 w-4" />
          <AlertTitle>A fila está vencida há {resumo?.atraso_minutos} min</AlertTitle>
          <AlertDescription>
            A entrega mais velha já passou da hora de ser tentada. Em geral isso quer dizer que
            o despachante (cron da função <code className="font-mono">eventos-despachante</code>)
            não está rodando.
          </AlertDescription>
        </Alert>
      )}

      {isLoading ? (
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6">
          {Array.from({ length: 6 }, (_, i) => <Skeleton key={i} className="h-[76px] w-full" />)}
        </div>
      ) : (
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6">
          <Kpi icon={Radio} valor={resumo?.destinos_ativos ?? 0} label={`rotas ativas (de ${resumo?.destinos_total ?? 0})`} alerta={semRota} />
          <Kpi icon={Send} valor={resumo?.eventos_total ?? 0} label="eventos publicados" />
          <Kpi icon={Clock} valor={resumo?.saida_pendente ?? 0} label="na fila de saída" />
          <Kpi icon={Skull} valor={resumo?.saida_morta ?? 0} label="entregas mortas" alerta={(resumo?.saida_morta ?? 0) > 0} />
          <Kpi icon={Inbox} valor={resumo?.entrada_total ?? 0} label="eventos recebidos" />
          <Kpi icon={AlertTriangle} valor={resumo?.entrada_pendente ?? 0} label="recebidos não processados" alerta={(resumo?.entrada_pendente ?? 0) > 0} />
        </div>
      )}

      <RotasBarramento />
      <FilaBarramento />
      <EntradaBarramento />
    </div>
  );
}
