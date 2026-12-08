import { useState } from 'react';
import { ShieldAlert, Trash2 } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Switch } from '@/components/ui/switch';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import { CONSENT_FORM_LABELS, type ContactSensitivePersonalData } from '@/hooks/useContactPersonalData';

const CONSENT_FORMS = Object.keys(CONSENT_FORM_LABELS);

export interface SensitivePersonalDataInput {
  religiao: string | null;
  religiao_consentimento_em: string | null;
  religiao_consentimento_forma: string | null;
  religiao_consentimento_evidencia: string | null;
  religiao_origem: string | null;
  observacoes: string | null;
}

export function SensitivePersonalDataCard({
  data,
  onSave,
  onClear,
}: {
  data: ContactSensitivePersonalData | null;
  onSave: (data: SensitivePersonalDataInput) => void;
  onClear: () => void;
}) {
  const [open, setOpen] = useState(false);
  const [religiao, setReligiao] = useState(data?.religiao ?? '');
  const [forma, setForma] = useState(data?.religiao_consentimento_forma ?? 'verbal');
  const [evidencia, setEvidencia] = useState(data?.religiao_consentimento_evidencia ?? '');
  const [observacoes, setObservacoes] = useState(data?.observacoes ?? '');
  const [consentiu, setConsentiu] = useState(!!data?.religiao_consentimento_em);
  // Religiao importada do Bitrix sem consentimento registrado: falta o vendedor confirmar.
  const semConsentimento = !!data?.religiao && !data?.religiao_consentimento_em
    && data?.religiao_origem === 'bitrix_sem_consentimento';

  const podeSalvar = religiao.trim().length > 0 && consentiu;

  const submit = () => {
    if (!podeSalvar) return;
    onSave({
      religiao: religiao.trim(),
      religiao_consentimento_em: data?.religiao_consentimento_em ?? new Date().toISOString(),
      religiao_consentimento_forma: forma,
      religiao_consentimento_evidencia: evidencia.trim() || null,
      religiao_origem: 'vendedor',
      observacoes: observacoes.trim() || null,
    });
    setOpen(false);
  };

  return (
    <Card className="border-warning/30">
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm font-medium">
          <div className="flex items-center gap-2">
            <ShieldAlert className="h-4 w-4 text-warning" />
            Dado sensivel
          </div>
          <Dialog open={open} onOpenChange={setOpen}>
            <DialogTrigger asChild>
              <Button variant="ghost" size="sm" className="h-6 px-2 text-xs">
                {data?.religiao ? 'Editar' : 'Informar'}
              </Button>
            </DialogTrigger>
            <DialogContent className="max-w-lg">
              <DialogHeader>
                <DialogTitle>Religiao (dado pessoal sensivel)</DialogTitle>
              </DialogHeader>
              <div className="space-y-3">
                <p className="text-xs text-muted-foreground">
                  LGPD art. 11: so registre com consentimento do titular. Visivel apenas para voce e para o
                  gestor da carteira; nao aparece em listas nem em exportacoes.
                </p>
                <div className="space-y-1">
                  <Label className="text-xs">Religiao</Label>
                  <Input
                    className="h-8"
                    value={religiao}
                    onChange={(e) => setReligiao(e.target.value)}
                    placeholder="Catolica, evangelica, espirita..."
                  />
                </div>
                <div className="flex items-center gap-2">
                  <Switch checked={consentiu} onCheckedChange={setConsentiu} />
                  <Label className="text-xs">Titular consentiu com o registro deste dado</Label>
                </div>
                <div className="grid grid-cols-2 gap-2">
                  <div className="space-y-1">
                    <Label className="text-xs">Forma do consentimento</Label>
                    <Select value={forma} onValueChange={setForma}>
                      <SelectTrigger className="h-8"><SelectValue /></SelectTrigger>
                      <SelectContent>
                        {CONSENT_FORMS.map((f) => (
                          <SelectItem key={f} value={f}>{CONSENT_FORM_LABELS[f]}</SelectItem>
                        ))}
                      </SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1">
                    <Label className="text-xs">Registrado em</Label>
                    <Input
                      className="h-8"
                      disabled
                      value={
                        data?.religiao_consentimento_em
                          ? new Date(data.religiao_consentimento_em).toLocaleString('pt-BR')
                          : 'sera gravado agora'
                      }
                    />
                  </div>
                </div>
                <div className="space-y-1">
                  <Label className="text-xs">Evidencia do consentimento</Label>
                  <Input
                    className="h-8"
                    value={evidencia}
                    onChange={(e) => setEvidencia(e.target.value)}
                    placeholder="Ex.: e-mail de 12/03/2026, gravacao da call"
                  />
                </div>
                <div className="space-y-1">
                  <Label className="text-xs">Observacoes</Label>
                  <Textarea
                    className="min-h-[60px] text-sm"
                    value={observacoes}
                    onChange={(e) => setObservacoes(e.target.value)}
                  />
                </div>
              </div>
              <DialogFooter>
                <Button variant="outline" size="sm" onClick={() => setOpen(false)}>Cancelar</Button>
                <Button size="sm" onClick={submit} disabled={!podeSalvar}>Salvar</Button>
              </DialogFooter>
            </DialogContent>
          </Dialog>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-2">
        {data?.religiao ? (
          <div className="rounded-lg border p-2.5 text-sm space-y-1">
            <div className="flex items-start justify-between gap-2">
              <p className="font-medium text-foreground">{data.religiao}</p>
              <button
                onClick={onClear}
                aria-label="Apagar dado sensivel"
                className="rounded p-0.5 text-muted-foreground hover:text-destructive transition-colors"
              >
                <Trash2 className="h-3 w-3" />
              </button>
            </div>
            {semConsentimento ? (
              <p role="alert" className="text-[10px] font-medium text-warning">
                Veio do Bitrix sem consentimento registrado. Confirme com o cliente e registre o consentimento, ou apague.
              </p>
            ) : (
            <p className="text-[10px] text-muted-foreground">
              Consentimento {CONSENT_FORM_LABELS[data.religiao_consentimento_forma ?? ''] ?? '—'}
              {data.religiao_consentimento_em
                ? ` em ${new Date(data.religiao_consentimento_em).toLocaleDateString('pt-BR')}`
                : ''}
            </p>
            )}
            {data.religiao_consentimento_evidencia && (
              <p className="text-[10px] text-muted-foreground italic">Evidencia: {data.religiao_consentimento_evidencia}</p>
            )}
            {data.observacoes && <p className="text-[10px] text-muted-foreground italic">{data.observacoes}</p>}
          </div>
        ) : (
          <p className="text-xs text-muted-foreground text-center py-4">
            Nenhum dado sensivel registrado (requer consentimento do titular)
          </p>
        )}
      </CardContent>
    </Card>
  );
}