import { useState, type ReactNode } from 'react';
import { ShieldAlert } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { CONSENT_FORM_LABELS } from '@/hooks/useContactPersonalData';
import { Campo } from './PersonalProfileFields';
import { textoOuNulo } from './personalProfile';

export interface Consentimento {
  em: string | null;
  forma: string | null;
  evidencia: string | null;
}

const SEM_CONSENTIMENTO: Consentimento = { em: null, forma: null, evidencia: null };

/** Formulario de um grupo sensivel: os campos vem em `children`, o consentimento e comum. */
export function ConsentedForm({ consentimento, temDado, temRegistro, onSalvar, onApagar, onClose, children }: {
  consentimento: Consentimento;
  /** O formulario tem algum campo preenchido. */
  temDado: boolean;
  /** Ja existe dado gravado (libera o Apagar). */
  temRegistro: boolean;
  onSalvar: (consentimento: Consentimento) => Promise<boolean>;
  onApagar: (consentimento: Consentimento) => Promise<boolean>;
  onClose: () => void;
  children: ReactNode;
}) {
  const [consentiu, setConsentiu] = useState(!!consentimento.em);
  const [forma, setForma] = useState(consentimento.forma ?? 'verbal');
  const [evidencia, setEvidencia] = useState(consentimento.evidencia ?? '');
  const [salvando, setSalvando] = useState(false);
  const podeSalvar = temDado && consentiu && !salvando;

  const executar = async (acao: () => Promise<boolean>) => {
    setSalvando(true);
    const concluiu = await acao();
    setSalvando(false);
    if (concluiu) onClose();
  };

  return (
    <>
      <div className="space-y-3">
        {children}
        <div className="flex items-center gap-2">
          <Switch id="sensivel-consentiu" checked={consentiu} onCheckedChange={setConsentiu} />
          <Label htmlFor="sensivel-consentiu" className="text-xs">Titular consentiu com o registro destes dados</Label>
        </div>
        <div className="grid grid-cols-2 gap-2">
          <Campo id="sensivel-forma" rotulo="Forma do consentimento">
            <Select value={forma} onValueChange={setForma}>
              <SelectTrigger id="sensivel-forma" className="h-8"><SelectValue /></SelectTrigger>
              <SelectContent>
                {Object.entries(CONSENT_FORM_LABELS).map(([valor, rotulo]) => (
                  <SelectItem key={valor} value={valor}>{rotulo}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </Campo>
          <Campo id="sensivel-em" rotulo="Registrado em">
            <Input id="sensivel-em" className="h-8" disabled
              value={consentimento.em ? new Date(consentimento.em).toLocaleString('pt-BR') : 'será gravado agora'} />
          </Campo>
        </div>
        <Campo id="sensivel-evidencia" rotulo="Evidência do consentimento">
          <Input id="sensivel-evidencia" className="h-8" value={evidencia} onChange={(e) => setEvidencia(e.target.value)}
            placeholder="Ex.: e-mail de 12/03/2026, gravação da ligação" />
        </Campo>
      </div>
      <DialogFooter>
        {temRegistro && (
          <Button variant="destructive" size="sm" className="sm:mr-auto" disabled={salvando}
            onClick={() => executar(() => onApagar(SEM_CONSENTIMENTO))}>
            Apagar dados
          </Button>
        )}
        <Button variant="outline" size="sm" onClick={onClose} disabled={salvando}>Cancelar</Button>
        <Button size="sm" disabled={!podeSalvar} onClick={() => executar(() => onSalvar({
          em: consentimento.em ?? new Date().toISOString(),
          forma,
          evidencia: textoOuNulo(evidencia),
        }))}>
          {salvando ? 'Salvando...' : 'Salvar'}
        </Button>
      </DialogFooter>
    </>
  );
}

/** Cartao de um grupo sensivel: resumo, consentimento registrado e botao de edicao. */
export function ConsentedDataCard({ titulo, temRegistro, consentimento, podeEditar, formulario, children }: {
  titulo: string;
  temRegistro: boolean;
  consentimento: Consentimento;
  podeEditar: boolean;
  formulario: (fechar: () => void) => ReactNode;
  children: ReactNode;
}) {
  const [aberto, setAberto] = useState(false);

  return (
    <Card className="border-warning/30">
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm font-medium">
          <div className="flex items-center gap-2">
            <ShieldAlert className="h-4 w-4 text-warning" />
            {titulo}
          </div>
          {podeEditar && (
            <Dialog open={aberto} onOpenChange={setAberto}>
              <DialogTrigger asChild>
                <Button variant="ghost" size="sm" className="h-6 px-2 text-xs" aria-label={`Editar ${titulo}`}>
                  {temRegistro ? 'Editar' : 'Informar'}
                </Button>
              </DialogTrigger>
              <DialogContent className="max-w-lg max-h-[90vh] overflow-y-auto">
                <DialogHeader>
                  <DialogTitle>{titulo} (dado protegido)</DialogTitle>
                  <DialogDescription className="text-xs">
                    Só registre com consentimento do titular (LGPD). Visível apenas para o dono da carteira e para
                    o gestor; não aparece em listas nem em exportações.
                  </DialogDescription>
                </DialogHeader>
                {formulario(() => setAberto(false))}
              </DialogContent>
            </Dialog>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent>
        {temRegistro ? (
          <div className="space-y-2">
            <dl className="space-y-2">{children}</dl>
            <p className="text-[10px] text-muted-foreground">
              Consentimento {CONSENT_FORM_LABELS[consentimento.forma ?? ''] ?? '—'}
              {consentimento.em ? ` em ${new Date(consentimento.em).toLocaleDateString('pt-BR')}` : ''}
            </p>
            {consentimento.evidencia && (
              <p className="text-[10px] text-muted-foreground italic">Evidência: {consentimento.evidencia}</p>
            )}
          </div>
        ) : (
          <p className="text-xs text-muted-foreground text-center py-4">
            {podeEditar
              ? 'Nada registrado (requer consentimento do titular)'
              : 'Nada registrado ou sem permissão para ver'}
          </p>
        )}
      </CardContent>
    </Card>
  );
}
