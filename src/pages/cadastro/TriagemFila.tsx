import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useActionToast } from '@/hooks/useActionToast';
import {
  PAPEIS_TRIAGEM,
  useConfirmarTriagem,
  type CadastroEmTriagem,
  type PapelTriagem,
} from '@/hooks/useTriagemCadastros';
import { parseApiError } from '@/lib/errorMessages';
import { EntityPicker } from '@/components/cadastro/EntityPicker';
import { useGestorDeLeads } from '@/hooks/useFilaDeLeads';
import { JuntarPendente } from './JuntarPendente';

const ORIGEM: Record<string, string> = { zapp: 'WhatsApp', hello: 'Ligação', site: 'Site' };
const CONFIANCA = { alta: 'certeza alta', media: 'certeza média', baixa: 'certeza baixa' } as const;

function LinhaTriagem({ item, gestor }: { item: CadastroEmTriagem; gestor: boolean }) {
  const [papel, setPapel] = useState<PapelTriagem | undefined>(item.papel ?? undefined);
  const [empresa, setEmpresa] = useState(
    item.company_id ? { id: item.company_id, label: item.empresa_nome ?? 'Sem nome' } : null,
  );
  const confirmar = useConfirmarTriagem();
  const { success, error } = useActionToast();
  const nome = item.nome ?? 'Sem nome';

  const onConfirmar = () => {
    if (!papel) return;
    confirmar.mutate(
      { contactId: item.contact_id, papel, companyId: empresa?.id ?? null },
      {
        onSuccess: () => success('Cadastro classificado', `${nome}: ${PAPEIS_TRIAGEM[papel]}`),
        onError: (e) => error('Não foi possível classificar', parseApiError(e)),
      },
    );
  };

  return (
    <li className="grid gap-3 py-4 md:grid-cols-[1fr_16rem_14rem_auto] md:items-end">
      <div className="space-y-1">
        <Link className="font-medium underline-offset-2 hover:underline" to={`/contatos/${item.contact_id}`}>
          {nome}
        </Link>
        <p className="text-sm text-muted-foreground">
          {[item.telefone, ORIGEM[item.origem], new Date(item.created_at).toLocaleDateString('pt-BR')]
            .filter(Boolean)
            .join(' · ')}
        </p>
        {item.status === 'sugerido' ? (
          <div className="flex flex-wrap items-center gap-2 text-sm">
            <Badge variant="secondary">Sugestão da IA{item.confianca ? `, ${CONFIANCA[item.confianca]}` : ''}</Badge>
            {item.prova && <span>“{item.prova}”</span>}
            {item.empresa_citada && <span className="text-muted-foreground">Empresa citada: {item.empresa_citada}</span>}
          </div>
        ) : item.empresa_citada ? (
          <p className="text-sm text-muted-foreground">Empresa informada: {item.empresa_citada}</p>
        ) : (
          <p className="text-sm text-muted-foreground">Ainda sem conversa suficiente para sugerir.</p>
        )}
      </div>
      <EntityPicker label="Empresa" entityType="company" value={empresa} onChange={setEmpresa} />
      <Select value={papel} onValueChange={(v) => setPapel(v as PapelTriagem)}>
        <SelectTrigger aria-label={`Papel de ${nome}`}>
          <SelectValue placeholder="Escolha o papel" />
        </SelectTrigger>
        <SelectContent>
          {Object.entries(PAPEIS_TRIAGEM).map(([valor, rotulo]) => (
            <SelectItem key={valor} value={valor}>
              {rotulo}
            </SelectItem>
          ))}
        </SelectContent>
      </Select>
      <Button onClick={onConfirmar} disabled={!papel || confirmar.isPending}>
        {confirmar.isPending ? 'Salvando...' : 'Confirmar'}
      </Button>
      {gestor && <JuntarPendente contactId={item.contact_id} nome={nome} />}
    </li>
  );
}

/** Quem chegou sozinho pelo WhatsApp, por ligação ou pelo site, com o papel sugerido, à espera de uma pessoa. */
export function TriagemFila({ itens }: { itens: CadastroEmTriagem[] }) {
  const { gestor } = useGestorDeLeads();
  return (
    <ul className="divide-y">
      {itens.map((item) => (
        <LinhaTriagem key={item.contact_id} item={item} gestor={gestor} />
      ))}
    </ul>
  );
}
