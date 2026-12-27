import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Button } from '@/components/ui/button';
import { EntityPicker } from '@/components/cadastro/EntityPicker';
import { useGestorDeLeads } from '@/hooks/useFilaDeLeads';
import { useDesfazerJuncao, useJuncoesRecentes, useJuntarPendente, useParecidosDoPendente } from '@/hooks/useJuntarPendente';

/** O pendente é alguém que já tem cadastro: o gestor escolhe quem, e tudo passa para o certo. */
export function JuntarPendente({ contactId, nome }: { contactId: string; nome: string }) {
  const [aberto, setAberto] = useState(false);
  const [outro, setOutro] = useState<{ id: string; label: string } | null>(null);
  const parecidos = useParecidosDoPendente(contactId, aberto);
  const juntar = useJuntarPendente();
  const juntarCom = (certoId: string) => juntar.mutate({ pendenteId: contactId, certoId });

  if (!aberto) {
    return <Button variant="link" size="sm" className="h-auto justify-self-start p-0" onClick={() => setAberto(true)}>Já tem cadastro? Juntar</Button>;
  }
  return (
    <section aria-label={`Juntar ${nome}`} className="space-y-3 rounded-md border p-3 text-sm md:col-span-full">
      <p className="text-muted-foreground">As conversas, os pedidos e os telefones passam para o cadastro escolhido. Dá para desfazer.</p>
      {parecidos.isLoading && <p className="text-muted-foreground">Procurando quem já tem cadastro...</p>}
      {parecidos.isError && (
        <p role="alert" className="text-destructive">
          Não foi possível procurar parecidos.{' '}
          <Button size="sm" variant="link" onClick={() => void parecidos.refetch()}>Tentar de novo</Button>
        </p>
      )}
      {parecidos.data?.length === 0 && <p>Ninguém com o mesmo e-mail, telefone ou nome. Se souber quem é, busque abaixo.</p>}
      <ul className="divide-y">
        {(parecidos.data ?? []).map((p) => (
          <li key={p.contact_id} className="flex flex-wrap items-center gap-2 py-2">
            <Link to={`/contatos/${p.contact_id}`} target="_blank" className="font-medium text-primary hover:underline">{p.nome}</Link>
            {[p.empresa, p.vendedor && `vendedor: ${p.vendedor}`].filter(Boolean).map((t) => <span key={t} className="text-muted-foreground">{t}</span>)}
            <span className="text-muted-foreground">mesmo {(p.por ?? []).join(' e ')}</span>
            <Button size="sm" className="ml-auto" disabled={juntar.isPending} onClick={() => juntarCom(p.contact_id)} aria-label={`Juntar a ${p.nome}`}>É esta pessoa</Button>
          </li>
        ))}
      </ul>
      <div className="flex flex-wrap items-end gap-2">
        <div className="min-w-64 flex-1"><EntityPicker label="Outra pessoa" entityType="contact" value={outro} onChange={setOutro} disabledIds={[contactId]} /></div>
        <Button size="sm" disabled={!outro || juntar.isPending} onClick={() => outro && juntarCom(outro.id)}>Juntar</Button>
        <Button size="sm" variant="ghost" onClick={() => setAberto(false)}>Cancelar</Button>
      </div>
    </section>
  );
}

/** Juntou errado: as últimas junções, com volta. Fica fora da fila para continuar à mão quando ela esvazia. */
export function JuncoesRecentes() {
  const { gestor } = useGestorDeLeads();
  const juncoes = useJuncoesRecentes(gestor);
  const desfazer = useDesfazerJuncao();
  if (!juncoes.data?.length) return null;
  return (
    <section aria-labelledby="juncoes-recentes" className="space-y-2 rounded-md border p-4 text-sm">
      <h3 id="juncoes-recentes" className="font-medium">Juntados por último</h3>
      <ul className="divide-y">
        {juncoes.data.map((j) => (
          <li key={j.id} className="flex flex-wrap items-center gap-2 py-2">
            <span>{j.nome_arquivado || 'Contato sem nome'} foi para <Link to={`/contatos/${j.contato_fica_id}`} className="text-primary hover:underline">{j.nome_fica || 'Contato sem nome'}</Link></span>
            <span className="text-muted-foreground">{new Date(j.feita_em).toLocaleDateString('pt-BR')}</span>
            <Button size="sm" variant="outline" className="ml-auto" disabled={desfazer.isPending} onClick={() => desfazer.mutate(j.id)} aria-label={`Desfazer a junção de ${j.nome_arquivado || 'contato sem nome'}`}>Desfazer</Button>
          </li>
        ))}
      </ul>
    </section>
  );
}
