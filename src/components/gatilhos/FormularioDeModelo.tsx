/** Formulário de um modelo de gatilho (`trigger_templates`). Criar e editar usam o mesmo. */
import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import {
  PERFIS_DISC_MODELO,
  ROTULO_TIPO_MODELO,
  TIPOS_MODELO_GATILHO,
  nomeDoGatilho,
  problemasDoModelo,
  type EntradaDeModelo,
  type GatilhoDoCatalogo,
  type PerfilDiscModelo,
  type TipoModeloGatilho,
} from '@/types/gatilhos';

interface Props {
  catalogo: readonly GatilhoDoCatalogo[];
  inicial?: Partial<EntradaDeModelo>;
  salvando: boolean;
  onSalvar: (entrada: EntradaDeModelo) => void;
  onCancelar: () => void;
}

const VAZIO: EntradaDeModelo = {
  trigger_type_id: '',
  template_type: 'message',
  title: '',
  content: '',
  trigger_application: '',
  best_for: [],
  combine_with: [],
  success_rate: 0,
  is_active: true,
};

export function FormularioDeModelo({ catalogo, inicial, salvando, onSalvar, onCancelar }: Props) {
  const [entrada, setEntrada] = useState<EntradaDeModelo>({ ...VAZIO, ...inicial });
  const problemas = problemasDoModelo(entrada);

  const alternarPerfil = (perfil: PerfilDiscModelo): void => {
    setEntrada((a) => ({
      ...a,
      best_for: a.best_for.includes(perfil)
        ? a.best_for.filter((p) => p !== perfil)
        : [...a.best_for, perfil],
    }));
  };

  const alternarCombinacao = (code: string): void => {
    setEntrada((a) => ({
      ...a,
      combine_with: a.combine_with.includes(code)
        ? a.combine_with.filter((c) => c !== code)
        : [...a.combine_with, code],
    }));
  };

  return (
    <div className="space-y-4 rounded-lg border border-border p-3">
      <div className="grid gap-3 sm:grid-cols-2">
        <div className="space-y-1.5">
          <Label htmlFor="modelo-gatilho" className="text-xs">Gatilho</Label>
          <Select
            value={entrada.trigger_type_id}
            onValueChange={(v) => setEntrada((a) => ({ ...a, trigger_type_id: v }))}
          >
            <SelectTrigger id="modelo-gatilho" aria-label="Gatilho do modelo">
              <SelectValue placeholder="Escolha o gatilho" />
            </SelectTrigger>
            <SelectContent>
              {catalogo.map((g) => (
                <SelectItem key={g.id} value={g.id}>{nomeDoGatilho(g)}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="modelo-tipo" className="text-xs">Onde se usa</Label>
          <Select
            value={entrada.template_type}
            onValueChange={(v) => setEntrada((a) => ({ ...a, template_type: v as TipoModeloGatilho }))}
          >
            <SelectTrigger id="modelo-tipo" aria-label="Tipo do modelo">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {TIPOS_MODELO_GATILHO.map((t) => (
                <SelectItem key={t} value={t}>{ROTULO_TIPO_MODELO[t]}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
      </div>

      <div className="space-y-1.5">
        <Label htmlFor="modelo-titulo" className="text-xs">Título</Label>
        <Input
          id="modelo-titulo"
          value={entrada.title}
          maxLength={120}
          onChange={(e) => setEntrada((a) => ({ ...a, title: e.target.value }))}
          placeholder="Ex.: Convite com prazo curto"
        />
      </div>

      <div className="space-y-1.5">
        <Label htmlFor="modelo-conteudo" className="text-xs">Texto do modelo</Label>
        <Textarea
          id="modelo-conteudo"
          rows={4}
          value={entrada.content}
          onChange={(e) => setEntrada((a) => ({ ...a, content: e.target.value }))}
          placeholder="O texto que você manda, pronto para ajustar o nome e a data."
        />
      </div>

      <div className="space-y-1.5">
        <Label htmlFor="modelo-aplicacao" className="text-xs">Como aplicar (opcional)</Label>
        <Textarea
          id="modelo-aplicacao"
          rows={2}
          value={entrada.trigger_application}
          onChange={(e) => setEntrada((a) => ({ ...a, trigger_application: e.target.value }))}
          placeholder="Em que momento da conversa isso funciona."
        />
      </div>

      <div className="space-y-2">
        <Label className="text-xs">Funciona melhor com (perfil DISC)</Label>
        <div className="flex gap-1.5">
          {PERFIS_DISC_MODELO.map((p) => {
            const ativo = entrada.best_for.includes(p);
            return (
              <button
                key={p}
                type="button"
                aria-pressed={ativo}
                aria-label={`Perfil ${p}`}
                onClick={() => alternarPerfil(p)}
                className={`px-3 py-1.5 rounded-md border text-xs ${
                  ativo ? 'border-primary bg-primary/10 font-medium' : 'border-border hover:bg-accent/40'
                }`}
              >
                {p}
              </button>
            );
          })}
        </div>
      </div>

      <div className="space-y-2">
        <Label className="text-xs">Combina com</Label>
        <div className="flex flex-wrap gap-1.5">
          {catalogo.map((g) => {
            const ativo = entrada.combine_with.includes(g.code);
            return (
              <button
                key={g.code}
                type="button"
                aria-pressed={ativo}
                aria-label={`Combina com ${nomeDoGatilho(g)}`}
                onClick={() => alternarCombinacao(g.code)}
                className={`px-2 py-1 rounded-md border text-[11px] ${
                  ativo ? 'border-primary bg-primary/10 font-medium' : 'border-border hover:bg-accent/40'
                }`}
              >
                {nomeDoGatilho(g)}
              </button>
            );
          })}
        </div>
      </div>

      <div className="grid gap-3 sm:grid-cols-2">
        <div className="space-y-1.5">
          <Label htmlFor="modelo-taxa" className="text-xs">Taxa de sucesso (0 a 100)</Label>
          <Input
            id="modelo-taxa"
            type="number"
            min={0}
            max={100}
            value={entrada.success_rate}
            onChange={(e) => setEntrada((a) => ({ ...a, success_rate: Number(e.target.value) }))}
          />
          <p className="text-[10px] text-muted-foreground">
            Preenchida à mão: nenhum registro de uso aponta para um modelo, então o número não
            pode ser calculado. É ela que decide qual modelo a sugestão escolhe.
          </p>
        </div>
        <div className="flex items-end">
          <label className="flex w-full items-center justify-between gap-2 rounded-md border border-border px-3 py-2">
            <span className="text-sm">Ativo</span>
            <Switch
              checked={entrada.is_active}
              onCheckedChange={(v) => setEntrada((a) => ({ ...a, is_active: v }))}
              aria-label="Modelo ativo"
            />
          </label>
        </div>
      </div>

      {problemas.length > 0 ? (
        <ul className="space-y-0.5">
          {problemas.map((p) => (
            <li key={p} className="text-[11px] text-destructive">{p}</li>
          ))}
        </ul>
      ) : null}

      <div className="flex gap-2">
        <Button
          type="button"
          size="sm"
          disabled={salvando || problemas.length > 0}
          onClick={() => onSalvar(entrada)}
        >
          {salvando ? 'Salvando…' : 'Salvar modelo'}
        </Button>
        <Button type="button" size="sm" variant="ghost" onClick={onCancelar} disabled={salvando}>
          Cancelar
        </Button>
      </div>
    </div>
  );
}
