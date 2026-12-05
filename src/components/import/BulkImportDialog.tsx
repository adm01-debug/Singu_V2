import { useState, useRef } from 'react';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { ScrollArea } from '@/components/ui/scroll-area';
import { MultiStepProgress } from '@/components/ui/multi-step-progress';
import { Progress } from '@/components/ui/progress';
import { Upload, FileSpreadsheet, CheckCircle2, AlertTriangle, X } from 'lucide-react';
import { useBulkImport, type ImportEntityType } from '@/hooks/useBulkImport';
import { cn } from '@/lib/utils';

interface BulkImportDialogProps {
  entityType: ImportEntityType;
  /** `null` nao renderiza gatilho: use com `open`/`onOpenChange`. */
  trigger?: React.ReactNode | null;
  /** Controle externo. Omitido, o dialogo gerencia o proprio estado como antes. */
  open?: boolean;
  onOpenChange?: (open: boolean) => void;
}

export function BulkImportDialog({ entityType, trigger, open: openProp, onOpenChange }: BulkImportDialogProps) {
  const [openInterno, setOpenInterno] = useState(false);
  const controlado = openProp !== undefined;
  const open = controlado ? openProp : openInterno;
  const setOpen = (valor: boolean) => {
    if (!controlado) setOpenInterno(valor);
    onOpenChange?.(valor);
  };
  const fileRef = useRef<HTMLInputElement>(null);
  const { parseFile, preview, headers, file, validFields, importMutation, reset, progresso, cancelarImportacao, isImporting } = useBulkImport(entityType);

  const label = entityType === 'contacts' ? 'Contatos' : 'Empresas';

  const handleFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const f = e.target.files?.[0];
    if (f) parseFile(f);
  };

  const handleImport = async () => {
    const result = await importMutation.mutateAsync();
    if (result.errors.length === 0) {
      setTimeout(() => { reset(); setOpen(false); }, 1500);
    }
  };

  const handleClose = () => {
    reset();
    setOpen(false);
  };

  const matchedHeaders = headers.filter(h => validFields.includes(h));
  const unmatchedHeaders = headers.filter(h => !validFields.includes(h) && h !== 'user_id');

  return (
    <Dialog
      open={open}
      onOpenChange={(v) => {
        // Durante a gravação o diálogo não fecha: esconder a barra deixaria o
        // usuário sem saber que o CSV continua entrando no banco.
        if (isImporting) return;
        if (!v) handleClose();
        else setOpen(true);
      }}
    >
      {trigger !== null && (
      <DialogTrigger asChild>
        {trigger ?? (
          <Button variant="outline" size="sm">
            <Upload className="h-4 w-4 mr-2" />
            Importar {label}
          </Button>
        )}
      </DialogTrigger>
      )}
      <DialogContent className="max-w-2xl">
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2">
            <FileSpreadsheet className="h-5 w-5 text-primary" />
            Importar {label} via CSV
          </DialogTitle>
        </DialogHeader>

        <MultiStepProgress
          steps={['Arquivo', 'Mapeamento', 'Importação']}
          currentStep={!file ? 0 : isImporting || importMutation.isSuccess ? 2 : 1}
          className="mb-2"
        />

        {!file ? (
          <div
            role="button"
            tabIndex={0}
            aria-label="Selecionar arquivo CSV para importar"
            className="border-2 border-dashed border-muted-foreground/25 rounded-lg p-10 text-center cursor-pointer hover:border-primary/50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 transition-colors"
            onClick={() => fileRef.current?.click()}
            onKeyDown={(e) => {
              if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                fileRef.current?.click();
              }
            }}
          >
            <Upload className="h-10 w-10 mx-auto text-muted-foreground mb-3" aria-hidden="true" />
            <p className="text-sm font-medium text-foreground">Clique para selecionar um arquivo CSV</p>
            <p className="text-xs text-muted-foreground mt-1">
              Colunas aceitas: {validFields.slice(0, 6).join(', ')}...
            </p>
            <input ref={fileRef} type="file" accept=".csv" aria-label="Arquivo CSV" className="sr-only" tabIndex={-1} onChange={handleFile} data-testid="bulk-import-file" />
          </div>
        ) : (
          <div className="space-y-4">
            {/* File info */}
            <div className="flex items-center justify-between p-3 bg-muted/50 rounded-lg">
              <div className="flex items-center gap-2">
                <FileSpreadsheet className="h-4 w-4 text-primary" />
                <span className="text-sm font-medium">{file.name}</span>
              </div>
              <Button variant="ghost" size="icon" aria-label="Fechar" onClick={reset} disabled={isImporting} className="h-9 w-9">
                <X className="h-4 w-4" />
              </Button>
            </div>

            {/* Column mapping */}
            <div>
              <p className="text-sm font-medium mb-2">Mapeamento de colunas</p>
              <div className="flex flex-wrap gap-1.5">
                {matchedHeaders.map(h => (
                  <Badge key={h} variant="default" className="text-xs">
                    <CheckCircle2 className="h-3 w-3 mr-1" /> {h}
                  </Badge>
                ))}
                {unmatchedHeaders.map(h => (
                  <Badge key={h} variant="outline" className="text-xs text-muted-foreground">
                    <AlertTriangle className="h-3 w-3 mr-1" /> {h} (ignorado)
                  </Badge>
                ))}
              </div>
            </div>

            {/* Preview */}
            {preview.length > 0 && (
              <div>
                <p className="text-sm font-medium mb-2">Pré-visualização ({preview.length} linhas)</p>
                <ScrollArea className="max-h-[200px] border rounded-lg">
                  <table className="w-full text-xs">
                    <thead>
                      <tr className="border-b bg-muted/50">
                        {matchedHeaders.map(h => (
                          <th key={h} className="p-2 text-left font-medium">{h}</th>
                        ))}
                      </tr>
                    </thead>
                    <tbody>
                      {preview.map((row, i) => (
                        <tr key={i} className="border-b">
                          {matchedHeaders.map(h => (
                            <td key={h} className="p-2 truncate max-w-[150px]">{row[h] ?? ''}</td>
                          ))}
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </ScrollArea>
              </div>
            )}

            {/* Progresso da gravação */}
            {isImporting && (
              <div className="space-y-2" role="status" aria-live="polite">
                <div className="flex items-center justify-between text-sm">
                  <span className="font-medium">Gravando registros...</span>
                  <span className="text-muted-foreground tabular-nums">
                    {progresso ? `${progresso.processados} de ${progresso.total}` : 'lendo o arquivo'}
                  </span>
                </div>
                <Progress value={progresso && progresso.total > 0 ? (progresso.processados / progresso.total) * 100 : 0} />
                <p className="text-xs text-muted-foreground">
                  Cancelar para no fim do lote atual. O que já foi gravado continua gravado.
                </p>
              </div>
            )}

            {/* Import result */}
            {importMutation.isSuccess && importMutation.data && (
              <div className={cn(
                'p-3 rounded-lg text-sm',
                importMutation.data.errors.length === 0 ? 'bg-success/10 text-success' : 'bg-warning/10 text-warning'
              )}>
                <p className="font-medium">
                  {importMutation.data.cancelado
                    ? `Interrompido: ${importMutation.data.success} de ${importMutation.data.total} gravados`
                    : `${importMutation.data.success}/${importMutation.data.total} importados com sucesso`}
                </p>
                {importMutation.data.errors.length > 0 && (
                  <ScrollArea className="max-h-[100px] mt-2">
                    {importMutation.data.errors.slice(0, 10).map((e, i) => (
                      <p key={i} className="text-xs">Linha {e.row}: {e.message}</p>
                    ))}
                  </ScrollArea>
                )}
              </div>
            )}

            {/* Actions */}
            <div className="flex justify-end gap-2">
              {isImporting ? (
                <Button variant="destructive" onClick={cancelarImportacao}>
                  Cancelar importação
                </Button>
              ) : (
                <>
                  <Button variant="outline" onClick={handleClose}>Cancelar</Button>
                  <Button onClick={handleImport} disabled={matchedHeaders.length === 0}>
                    Importar {label}
                  </Button>
                </>
              )}
            </div>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
