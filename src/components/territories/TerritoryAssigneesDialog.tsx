import { useState } from 'react';
import { Trash2, UserPlus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  alreadyAssigned, useTeamUsers, useTerritoryAssignees, useTerritoryAssignmentActions,
} from '@/hooks/useTerritoryAssignments';

interface Props {
  territory: { id: string; name: string } | null;
  canEdit: boolean;
  onClose: () => void;
}

export function TerritoryAssigneesDialog({ territory, canEdit, onClose }: Props) {
  const id = territory?.id ?? null;
  const { data: assignees = [], isLoading, isError, refetch } = useTerritoryAssignees(id);
  const { data: users = [] } = useTeamUsers(canEdit && !!id);
  const { assign, unassign } = useTerritoryAssignmentActions(id ?? '');
  const [pick, setPick] = useState('');

  const available = users.filter((u) => !alreadyAssigned(assignees, u.id));

  return (
    <Dialog open={!!territory} onOpenChange={(o) => { if (!o) { setPick(''); onClose(); } }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Responsáveis — {territory?.name}</DialogTitle>
          <DialogDescription>Quem atende as empresas e contatos deste território.</DialogDescription>
        </DialogHeader>

        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar.{' '}
          <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && assignees.length === 0 && (
          <p className="text-sm text-muted-foreground">Nenhum responsável definido para este território.</p>
        )}
        <ul className="space-y-2">
          {assignees.map((a) => (
            <li key={a.id} className="flex items-center justify-between rounded-md border p-2 text-sm">
              <div><p className="font-medium">{a.name}</p><p className="text-xs text-muted-foreground">{a.email}</p></div>
              {canEdit && (
                <Button size="icon" variant="ghost" aria-label={`Remover ${a.name}`} onClick={() => unassign.mutate(a.id)}>
                  <Trash2 className="h-4 w-4 text-destructive" />
                </Button>
              )}
            </li>
          ))}
        </ul>

        {canEdit && (
          <div className="flex items-center gap-2">
            <Select value={pick} onValueChange={setPick}>
              <SelectTrigger><SelectValue placeholder="Adicionar responsável" /></SelectTrigger>
              <SelectContent>
                {available.map((u) => <SelectItem key={u.id} value={u.id}>{u.name}</SelectItem>)}
              </SelectContent>
            </Select>
            <Button disabled={!pick || assign.isPending}
              onClick={() => assign.mutate({ userId: pick, current: assignees }, { onSuccess: () => setPick('') })}>
              <UserPlus className="mr-1 h-4 w-4" /> Adicionar
            </Button>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
