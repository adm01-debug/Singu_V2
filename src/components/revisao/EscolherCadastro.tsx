import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { EntityPicker } from '@/components/cadastro/EntityPicker';
import { useCandidatosDoCaso, useEscolherNoCaso, useNenhumServe } from '@/hooks/useRevisaoLead';

/** Qual destes é o certo? A pessoa escolhe um candidato, busca outro ou diz que nenhum serve. */
export function EscolherCadastro({ casoId, lado }: { casoId: string; lado: 'contact' | 'company' }) {
  const candidatos = useCandidatosDoCaso(casoId, true);
  const escolher = useEscolherNoCaso();
  const nenhum = useNenhumServe();
  const [outro, setOutro] = useState<{ id: string; label: string } | null>(null);
  const [motivo, setMotivo] = useState<string | null>(null);
  const lista = candidatos.data ?? [];
  const total = lista[0]?.total ?? 0;
  const ocupado = escolher.isPending || nenhum.isPending;

  return (
    <section aria-label="Escolher o cadastro certo" className="space-y-2 rounded-md border border-border p-3 text-sm">
      {candidatos.isLoading && <p className="text-muted-foreground">Procurando quem combina...</p>}
      {candidatos.isError && (
        <p role="alert" className="text-destructive">
          Não foi possível procurar.{' '}
          <Button size="sm" variant="link" onClick={() => void candidatos.refetch()}>Tentar de novo</Button>
        </p>
      )}
      {candidatos.data?.length === 0 && <p>Ninguém combina com este lead. Se souber quem é, busque abaixo.</p>}
      {total > lista.length && <p className="text-muted-foreground">Mostrando {lista.length} de {total}. Se não estiver aqui, busque pelo nome.</p>}
      <ul className="divide-y">
        {lista.map((c) => (
          <li key={c.id} className="flex flex-wrap items-center gap-2 py-2">
            <Link to={`${lado === 'contact' ? '/contatos/' : '/empresas/'}${c.id}`} target="_blank" className="font-medium text-primary hover:underline">{c.nome}</Link>
            {[c.detalhe, c.vendedor && `vendedor: ${c.vendedor}`].filter(Boolean).map((t) => <span key={t} className="text-muted-foreground">{t}</span>)}
            <span className="text-muted-foreground">por {(c.por ?? []).join(', ')}</span>
            <Button size="sm" className="ml-auto" disabled={ocupado} onClick={() => escolher.mutate({ casoId, escolha: c.id })} aria-label={`Ligar a ${c.nome}`}>É este</Button>
          </li>
        ))}
      </ul>
      <div className="flex flex-wrap items-end gap-2">
        <div className="min-w-64 flex-1">
          <EntityPicker label={lado === 'contact' ? 'Outro contato' : 'Outra empresa'} entityType={lado} value={outro} onChange={setOutro} />
        </div>
        <Button size="sm" disabled={!outro || ocupado} onClick={() => outro && escolher.mutate({ casoId, escolha: outro.id })}>Ligar</Button>
        {motivo === null && <Button size="sm" variant="outline" onClick={() => setMotivo('')}>Nenhum destes</Button>}
      </div>
      {motivo !== null && (
        <div className="flex flex-wrap items-center gap-2">
          <Input className="min-w-64 flex-1" aria-label="Por que nenhum serve?" placeholder="Por que nenhum serve?" maxLength={500} value={motivo} onChange={(e) => setMotivo(e.target.value)} />
          <Button size="sm" disabled={motivo.trim().length < 3 || ocupado} onClick={() => nenhum.mutate({ casoId, motivo: motivo.trim() })}>Anotar e deixar na fila</Button>
        </div>
      )}
    </section>
  );
}
