import { useState } from "react";
import { Database, Loader2, CheckCircle2 } from "lucide-react";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { supabase } from "@/integrations/supabase/client";
import { parseApiError } from "@/lib/errorMessages";
import { toast } from "sonner";

interface EnrichResult {
  enriched: number;
  errors: number;
  total: number;
}

/** Sincroniza com o banco externo os contatos sem empresa/estagio (edge `enrich-contacts`). */
export function ExternalSyncCard() {
  const [running, setRunning] = useState(false);
  const [result, setResult] = useState<EnrichResult | null>(null);

  async function run() {
    setRunning(true);
    try {
      const { data, error } = await supabase.functions.invoke<EnrichResult & { status?: string }>("enrich-contacts");
      if (error) throw error;
      if (!data) throw new Error("Resposta vazia do enriquecimento");
      setResult({ enriched: data.enriched ?? 0, errors: data.errors ?? 0, total: data.total ?? 0 });
      toast.success(`${data.enriched ?? 0} contato(s) enriquecido(s)`);
    } catch (e) {
      toast.error(parseApiError(e));
    } finally {
      setRunning(false);
    }
  }

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Database className="h-4 w-4" /> Sincronizar com o banco externo
        </CardTitle>
        <CardDescription>
          Preenche empresa, cargo e est?gio de relacionamento dos contatos a partir da base externa, casando por telefone.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Button size="sm" onClick={run} disabled={running}>
          {running ? <Loader2 className="h-4 w-4 mr-1 animate-spin" /> : <Database className="h-4 w-4 mr-1" />}
          Enriquecer contatos pendentes
        </Button>
        {result && (
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <Badge variant="outline" className="border-success/40 text-success">
              <CheckCircle2 className="h-3 w-3 mr-1" /> {result.enriched} enriquecidos
            </Badge>
            <Badge variant="outline">{result.total - result.enriched - result.errors} sem correspond?ncia</Badge>
            {result.errors > 0 && <Badge variant="outline" className="border-destructive/40 text-destructive">{result.errors} com erro</Badge>}
            <span className="text-muted-foreground">{result.total} avaliados</span>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
