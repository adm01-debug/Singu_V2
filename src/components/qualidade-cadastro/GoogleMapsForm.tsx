import { useState } from 'react';
import { Loader2, MapPin } from 'lucide-react';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Button } from '@/components/ui/button';
import { useSalvarGoogleMaps } from '@/hooks/useQualidadeCadastro';

interface Props {
  empresaId: string;
}

const VAZIO = { url: '', placeId: '', handle: '', latitude: '', longitude: '' };

export function GoogleMapsForm({ empresaId }: Props) {
  const salvar = useSalvarGoogleMaps();
  const [form, setForm] = useState(VAZIO);
  const campo = (nome: keyof typeof VAZIO) => ({
    value: form[nome],
    disabled: salvar.isPending,
    onChange: (e: React.ChangeEvent<HTMLInputElement>) => setForm((f) => ({ ...f, [nome]: e.target.value })),
  });

  const enviar = (e: React.FormEvent) => {
    e.preventDefault();
    salvar.mutate({ empresaId, ...form }, { onSuccess: () => setForm(VAZIO) });
  };

  return (
    <form onSubmit={enviar} className="space-y-3">
      <h3 className="flex items-center gap-2 text-sm font-semibold">
        <MapPin className="h-4 w-4" /> Localização no Google Maps
      </h3>
      <div className="space-y-1">
        <Label htmlFor="gm-url">Link do Google Maps</Label>
        <Input id="gm-url" placeholder="https://maps.app.goo.gl/..." {...campo('url')} />
      </div>
      <div className="grid gap-3 sm:grid-cols-2">
        <div className="space-y-1">
          <Label htmlFor="gm-place">Place ID (opcional)</Label>
          <Input id="gm-place" placeholder="ChIJ..." {...campo('placeId')} />
        </div>
        <div className="space-y-1">
          <Label htmlFor="gm-handle">Identificador (opcional)</Label>
          <Input id="gm-handle" {...campo('handle')} />
        </div>
        <div className="space-y-1">
          <Label htmlFor="gm-lat">Latitude (opcional)</Label>
          <Input id="gm-lat" inputMode="decimal" placeholder="-23.5505" {...campo('latitude')} />
        </div>
        <div className="space-y-1">
          <Label htmlFor="gm-lng">Longitude (opcional)</Label>
          <Input id="gm-lng" inputMode="decimal" placeholder="-46.6333" {...campo('longitude')} />
        </div>
      </div>
      <Button type="submit" disabled={salvar.isPending || !form.url.trim()}>
        {salvar.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
        Salvar localização
      </Button>
    </form>
  );
}
