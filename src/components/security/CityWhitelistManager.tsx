import { useState } from 'react';
import { Building, Plus, Trash2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { useCityWhitelist, validateCity } from '@/hooks/useCityWhitelist';

export function CityWhitelistManager() {
  const { list, add, toggle, remove } = useCityWhitelist();
  const cities = list.data ?? [];
  const [country, setCountry] = useState('BR');
  const [city, setCity] = useState('');
  const [region, setRegion] = useState('');
  const [touched, setTouched] = useState(false);

  const input = { country_code: country, city_name: city, region };
  const error = touched ? validateCity(input, cities) : null;

  const submit = () => {
    setTouched(true);
    if (validateCity(input, cities)) return;
    add.mutate(input, { onSuccess: () => { setCity(''); setRegion(''); setTouched(false); } });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-sm"><Building className="h-4 w-4 text-primary" />Cidades permitidas</CardTitle>
        <CardDescription className="text-xs">
          Refina o bloqueio por país: liste as cidades de onde o acesso é esperado em ambientes corporativos restritos.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex flex-wrap gap-2">
          <Input className="h-8 w-16" maxLength={2} value={country} aria-label="País (2 letras)"
            onChange={(e) => setCountry(e.target.value.toUpperCase())} />
          <Input className="h-8 min-w-40 flex-1" placeholder="Cidade" value={city} aria-label="Cidade"
            onChange={(e) => setCity(e.target.value)} aria-invalid={!!error} />
          <Input className="h-8 w-28" placeholder="UF / região" value={region} aria-label="Região"
            onChange={(e) => setRegion(e.target.value)} />
          <Button size="sm" onClick={submit} disabled={add.isPending}><Plus className="mr-1 h-4 w-4" />Adicionar</Button>
        </div>
        {error && <p className="text-xs text-destructive">{error}</p>}

        {list.isLoading && <Skeleton className="h-16" />}
        {list.isError && <p className="text-sm text-destructive">Não foi possível carregar as cidades.{' '}
          <button className="underline" onClick={() => list.refetch()}>Tentar de novo</button></p>}
        {!list.isLoading && !list.isError && cities.length === 0 && (
          <p className="py-2 text-center text-xs text-muted-foreground">Nenhuma cidade cadastrada — sem restrição por cidade.</p>
        )}
        <ul className="space-y-1">
          {cities.map((c) => (
            <li key={c.id} className="flex items-center justify-between rounded-md border px-3 py-1.5 text-sm">
              <span className="flex items-center gap-2">
                <Badge variant="outline">{c.country_code}</Badge>
                {c.city_name}{c.region ? ` — ${c.region}` : ''}
              </span>
              <span className="flex items-center gap-2">
                <Switch checked={c.is_active ?? true} aria-label={`Ativar ${c.city_name}`}
                  onCheckedChange={(v) => toggle.mutate({ id: c.id, is_active: v })} />
                <Button size="icon" variant="ghost" aria-label={`Remover ${c.city_name}`} onClick={() => remove.mutate(c.id)}>
                  <Trash2 className="h-4 w-4 text-destructive" /></Button>
              </span>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
