import { AlertCircle, RefreshCw } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { useAuth } from '@/hooks/useAuth';
import type { Contact } from '@/hooks/useContactDetail';
import { useContactPersonalData, usePersonalDataMutations, type SensitivePersonalDataUpdate } from '@/hooks/useContactPersonalData';
import { parseApiError } from '@/lib/errorMessages';
import { DocumentsDataCard } from './DocumentsDataCard';
import { HealthDataCard } from './HealthDataCard';
import { PersonalProfileCard, type PersonalProfileUpdate } from './PersonalProfileCard';

export function PersonalProfileSection({ contact, onSaveProfile }: {
  contact: Contact;
  /** Devolve null quando a gravacao falha (o aviso ja foi mostrado por quem grava). */
  onSaveProfile: (dados: PersonalProfileUpdate) => Promise<unknown>;
}) {
  const { user } = useAuth();
  const { sensitive, isLoading, error, refetch } = useContactPersonalData(contact.id);
  const { saveSensitive } = usePersonalDataMutations(contact.id);
  // RLS: o gestor le a ficha da equipe, mas so o dono da carteira grava.
  const podeEditar = !!user && contact.user_id === user.id;

  const salvarSensivel = (dados: SensitivePersonalDataUpdate) =>
    saveSensitive.mutateAsync(dados).then(() => true, () => false);

  return (
    <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
      <PersonalProfileCard
        contact={contact}
        podeEditar={podeEditar}
        onSave={async (dados) => !!(await onSaveProfile(dados))}
      />
      {isLoading ? (
        <>
          <Skeleton className="h-32 rounded-lg" aria-label="Carregando documentos" />
          <Skeleton className="h-32 rounded-lg" aria-label="Carregando saúde" />
        </>
      ) : error ? (
        // Sem os dados atuais nao ha edicao: salvar por cima apagaria o que nao foi lido.
        <Card role="alert" className="border-destructive/30 lg:col-span-2">
          <CardContent className="py-6 text-center space-y-2">
            <AlertCircle className="h-6 w-6 text-destructive mx-auto" />
            <p className="text-sm font-medium text-foreground">Não foi possível carregar documentos e saúde</p>
            <p className="text-xs text-muted-foreground">{parseApiError(error)}</p>
            <Button variant="outline" size="sm" onClick={() => refetch()}>
              <RefreshCw className="h-3 w-3 mr-1.5" />
              Tentar novamente
            </Button>
          </CardContent>
        </Card>
      ) : (
        <>
          <DocumentsDataCard data={sensitive} podeEditar={podeEditar} onSave={salvarSensivel} />
          <HealthDataCard data={sensitive} podeEditar={podeEditar} onSave={salvarSensivel} />
        </>
      )}
    </div>
  );
}
