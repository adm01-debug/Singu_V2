import { Helmet } from 'react-helmet-async';
import { AjusteEstoqueCard } from '@/components/admin/AjusteEstoqueCard';
import { VerificacaoParceirosCard } from '@/components/admin/VerificacaoParceirosCard';
import { StatusWhatsappCard } from '@/components/admin/StatusWhatsappCard';
import { ExecutarAutomacaoCard } from '@/components/admin/ExecutarAutomacaoCard';
import { PrivacidadeCard } from '@/components/admin/PrivacidadeCard';
import { RotinaCard } from '@/components/admin/RotinaCard';

export default function AdminSistema() {
  return (
    <>
      <Helmet><title>Rotinas do sistema | SINGU</title></Helmet>
      <div className="mx-auto max-w-4xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="text-2xl font-bold tracking-tight">Rotinas do sistema</h1>
          <p className="text-sm text-muted-foreground">Rotinas de manutenção restritas a administradores. Cada execução é registrada no log da função.</p>
        </header>

        <h2 className="pt-2 text-lg font-semibold">Diagnóstico e geração</h2>
        <RotinaCard titulo="Verificar descumprimento de SLA" descricao="Confere as regras de SLA ativas e registra uma violação para cada empresa sem nenhuma interação dentro do prazo."
          montar={() => ({ acao: 'verificar_sla' })} rotuloBotao="Verificar" />
        <RotinaCard titulo="Alertas de inatividade" descricao="Gera alertas para empresas sem interação há mais dias que o limite (alertas resolvidos há mais de 30 dias são limpos)."
          parametro={{ rotulo: 'Dias sem contato', padrao: '30', min: 7, max: 365 }} montar={(n) => ({ acao: 'alertas_inatividade', dias: n })} rotuloBotao="Gerar alertas" />
        <RotinaCard titulo="Oportunidades de cross-sell" descricao="Identifica clientes ativos com potencial de venda cruzada."
          parametro={{ rotulo: 'Máximo de clientes', padrao: '50', min: 1, max: 500 }} montar={(n) => ({ acao: 'oportunidades_cross_sell', limite: n })} rotuloBotao="Identificar" />
        <RotinaCard titulo="Oportunidades de upsell" descricao="Identifica clientes que compraram e podem comprar mais."
          parametro={{ rotulo: 'Máximo de clientes', padrao: '50', min: 1, max: 500 }} montar={(n) => ({ acao: 'oportunidades_upsell', limite: n })} rotuloBotao="Identificar" />
        <RotinaCard titulo="Previsão histórica de vendas" descricao="Projeta os próximos meses a partir da média e do crescimento dos últimos seis meses."
          parametro={{ rotulo: 'Meses à frente', padrao: '6', min: 1, max: 24 }} montar={(n) => ({ acao: 'previsao_historica', meses: n })} rotuloBotao="Projetar" />
        <RotinaCard titulo="Processar ações agendadas" descricao="Marca como “em processamento” as tarefas agendadas cujo horário já chegou, em lote (não envia nada sozinha)."
          parametro={{ rotulo: 'Tamanho do lote', padrao: '50', min: 1, max: 200 }} montar={(n) => ({ acao: 'processar_acoes_agendadas', lote: n })} rotuloBotao="Processar" />

        <VerificacaoParceirosCard />
        <ExecutarAutomacaoCard />
        <StatusWhatsappCard />

        <h2 className="pt-2 text-lg font-semibold">Qualidade de dados</h2>
        <RotinaCard titulo="Procurar empresas duplicadas por CNPJ" descricao="Registra como candidatas a duplicata (100% de similaridade) os pares de empresas com o mesmo CNPJ; a mescla é feita em Carteira em lote."
          montar={() => ({ acao: 'duplicatas_cnpj' })} rotuloBotao="Procurar" />
        <RotinaCard titulo="Normalizar CNPJs (simulação)" descricao="Mostra quantos CNPJs têm pontuação e seriam deixados só com números. Não grava nada."
          montar={() => ({ acao: 'normalizar_cnpj', simular: true })} rotuloBotao="Simular" />
        <RotinaCard titulo="Normalizar CNPJs (gravar)" descricao="Remove pontos, barra e traço dos CNPJs de todas as empresas. Rode a simulação antes."
          montar={() => ({ acao: 'normalizar_cnpj', simular: false, confirmar: true })} destrutiva rotuloBotao="Normalizar" />

        <h2 className="pt-2 text-lg font-semibold">Privacidade e retenção</h2>
        <PrivacidadeCard />
        <RotinaCard titulo="Retenção de dados (simulação)" descricao="Mostra, por tabela, quantos registros vencidos pelas políticas de retenção seriam apagados. Não apaga nada."
          montar={() => ({ acao: 'retencao_dados', simular: true })} rotuloBotao="Simular" />
        <RotinaCard titulo="Retenção de dados (aplicar)" descricao="Apaga os registros vencidos de cada política de retenção ativa e atualiza a data da última execução. Rode a simulação antes."
          montar={(_n, c) => ({ acao: 'retencao_dados', simular: false, confirmar: c })} destrutiva rotuloBotao="Aplicar" />

        <h2 className="pt-2 text-lg font-semibold">Estoque</h2>
        <AjusteEstoqueCard />

        <h2 className="pt-2 text-lg font-semibold">Limpeza (apaga dados, sem volta)</h2>
        <RotinaCard titulo="Limpar notificações lidas antigas" descricao="Apaga notificações já lidas criadas há mais dias que o limite."
          parametro={{ rotulo: 'Mais antigas que (dias)', padrao: '90', min: 30, max: 3650 }} montar={(n, c) => ({ acao: 'limpar_notificacoes', dias: n, confirmar: c })} destrutiva rotuloBotao="Apagar" />
        <RotinaCard titulo="Limpar log de auditoria antigo" descricao="Apaga registros de auditoria mais antigos que o período de retenção."
          parametro={{ rotulo: 'Manter (dias)', padrao: '365', min: 90, max: 3650 }} montar={(n, c) => ({ acao: 'limpar_auditoria', dias: n, confirmar: c })} destrutiva rotuloBotao="Apagar" />
        <RotinaCard titulo="Limpar registros órfãos" descricao="Apaga e-mails, telefones e outros registros ligados a contatos ou empresas que não existem mais (não mexe em cadastros válidos)."
          montar={(_n, c) => ({ acao: 'limpar_orfaos', confirmar: c })} destrutiva rotuloBotao="Apagar" />
      </div>
    </>
  );
}
