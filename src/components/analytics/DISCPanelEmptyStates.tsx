import { Brain, FileQuestion } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Link } from 'react-router-dom';

/**
 * IA_I-008: os paineis de DISC mostravam zero sem explicar o motivo. Sem contato
 * com perfil comportamental a tela precisa dizer como passar a ter dado.
 */
export function DISCSemDados({
  titulo,
  descricao,
}: {
  titulo: string;
  descricao: string;
}) {
  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center gap-2 text-sm">
          <Brain className="h-4 w-4 text-primary" />
          {titulo}
        </CardTitle>
      </CardHeader>
      <CardContent>
        <div className="flex flex-col items-center gap-3 py-6 text-center">
          <FileQuestion className="h-8 w-8 text-muted-foreground" aria-hidden="true" />
          <p className="text-sm text-muted-foreground max-w-md">{descricao}</p>
          <Button asChild variant="outline" size="sm">
            <Link to="/contatos">Abrir contatos</Link>
          </Button>
        </div>
      </CardContent>
    </Card>
  );
}
