import { useState } from 'react';
import { Plus, Smile, Trash2 } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import type { Contact } from '@/hooks/useContactDetail';
import type { TablesUpdate } from '@/integrations/supabase/types';
import { Campo, Linha, OPCOES_UF, SelectOpcional } from './PersonalProfileFields';
import { SIGNOS, lerPets, linhasParaLista, textoOuNulo } from './personalProfile';

export type PersonalProfileUpdate = Pick<TablesUpdate<'contacts'>,
  | 'time_futebol' | 'signo' | 'naturalidade_cidade' | 'naturalidade_uf' | 'tem_filhos' | 'pets'
  | 'bebidas_preferidas' | 'presente_preferencia' | 'presentes_recebidos'>;

const OPCOES_SIGNO = SIGNOS.map((s) => ({ valor: s as string, rotulo: s as string }));
const OPCOES_FILHOS = [{ valor: 'sim', rotulo: 'Sim' }, { valor: 'nao', rotulo: 'Não' }];

function PersonalProfileForm({ contact, onSave, onClose }: {
  contact: Contact;
  onSave: (dados: PersonalProfileUpdate) => Promise<boolean>;
  onClose: () => void;
}) {
  const [time, setTime] = useState(contact.time_futebol ?? '');
  const [signo, setSigno] = useState(contact.signo ?? '');
  const [cidade, setCidade] = useState(contact.naturalidade_cidade ?? '');
  const [uf, setUf] = useState(contact.naturalidade_uf ?? '');
  const [filhos, setFilhos] = useState(contact.tem_filhos == null ? '' : contact.tem_filhos ? 'sim' : 'nao');
  const [pets, setPets] = useState(() => lerPets(contact.pets));
  const [bebidas, setBebidas] = useState((contact.bebidas_preferidas ?? []).join('\n'));
  const [preferencia, setPreferencia] = useState(contact.presente_preferencia ?? '');
  const [recebidos, setRecebidos] = useState((contact.presentes_recebidos ?? []).join('\n'));
  const [salvando, setSalvando] = useState(false);

  const alterarPet = (indice: number, campo: 'nome' | 'especie', valor: string) =>
    setPets((atual) => atual.map((pet, i) => (i === indice ? { ...pet, [campo]: valor } : pet)));

  const salvar = async () => {
    setSalvando(true);
    const salvou = await onSave({
      time_futebol: textoOuNulo(time),
      signo: signo || null,
      naturalidade_cidade: textoOuNulo(cidade),
      naturalidade_uf: uf || null,
      tem_filhos: filhos === '' ? null : filhos === 'sim',
      pets: pets
        .map((pet) => ({ nome: pet.nome.trim(), especie: pet.especie.trim() }))
        .filter((pet) => pet.nome || pet.especie),
      bebidas_preferidas: linhasParaLista(bebidas),
      presente_preferencia: textoOuNulo(preferencia),
      presentes_recebidos: linhasParaLista(recebidos),
    });
    setSalvando(false);
    if (salvou) onClose();
  };

  return (
    <>
      <div className="space-y-3">
        <div className="grid grid-cols-2 gap-2">
          <Campo id="perfil-time" rotulo="Time de futebol">
            <Input id="perfil-time" className="h-8" value={time} onChange={(e) => setTime(e.target.value)} />
          </Campo>
          <Campo id="perfil-signo" rotulo="Signo">
            <SelectOpcional id="perfil-signo" valor={signo} onChange={setSigno} opcoes={OPCOES_SIGNO} />
          </Campo>
          <Campo id="perfil-cidade" rotulo="Cidade onde nasceu">
            <Input id="perfil-cidade" className="h-8" value={cidade} onChange={(e) => setCidade(e.target.value)} />
          </Campo>
          <Campo id="perfil-uf" rotulo="Estado onde nasceu">
            <SelectOpcional id="perfil-uf" valor={uf} onChange={setUf} opcoes={OPCOES_UF} />
          </Campo>
          <Campo id="perfil-filhos" rotulo="Tem filhos?">
            <SelectOpcional id="perfil-filhos" valor={filhos} onChange={setFilhos} opcoes={OPCOES_FILHOS} />
          </Campo>
        </div>
        <fieldset className="space-y-1">
          <legend className="text-xs font-medium">Pets</legend>
          {pets.map((pet, i) => (
            <div key={i} className="flex items-center gap-2">
              <Input className="h-8" aria-label={`Nome do pet ${i + 1}`} placeholder="Nome"
                value={pet.nome} onChange={(e) => alterarPet(i, 'nome', e.target.value)} />
              <Input className="h-8" aria-label={`Espécie do pet ${i + 1}`} placeholder="Cachorro, gato..."
                value={pet.especie} onChange={(e) => alterarPet(i, 'especie', e.target.value)} />
              <Button type="button" variant="ghost" size="icon" className="h-8 w-8 shrink-0"
                aria-label={`Remover pet ${i + 1}`} onClick={() => setPets((atual) => atual.filter((_, j) => j !== i))}>
                <Trash2 className="h-3 w-3" />
              </Button>
            </div>
          ))}
          <Button type="button" variant="outline" size="sm" className="h-7 text-xs"
            onClick={() => setPets((atual) => [...atual, { nome: '', especie: '' }])}>
            <Plus className="h-3 w-3 mr-1" />
            Adicionar pet
          </Button>
        </fieldset>
        <Campo id="perfil-bebidas" rotulo="Bebidas preferidas (uma por linha)">
          <Textarea id="perfil-bebidas" className="min-h-[60px] text-sm" value={bebidas} onChange={(e) => setBebidas(e.target.value)} />
        </Campo>
        <Campo id="perfil-preferencia" rotulo="O que gosta de ganhar (e o que evitar)">
          <Textarea id="perfil-preferencia" className="min-h-[60px] text-sm" value={preferencia} onChange={(e) => setPreferencia(e.target.value)} />
        </Campo>
        <Campo id="perfil-recebidos" rotulo="Presentes já recebidos da Promo (um por linha)">
          <Textarea id="perfil-recebidos" className="min-h-[60px] text-sm" value={recebidos} onChange={(e) => setRecebidos(e.target.value)} />
        </Campo>
      </div>
      <DialogFooter>
        <Button variant="outline" size="sm" onClick={onClose} disabled={salvando}>Cancelar</Button>
        <Button size="sm" onClick={salvar} disabled={salvando}>{salvando ? 'Salvando...' : 'Salvar'}</Button>
      </DialogFooter>
    </>
  );
}

export function PersonalProfileCard({ contact, podeEditar, onSave }: {
  contact: Contact;
  podeEditar: boolean;
  onSave: (dados: PersonalProfileUpdate) => Promise<boolean>;
}) {
  const [aberto, setAberto] = useState(false);
  const naturalidade = [contact.naturalidade_cidade, contact.naturalidade_uf].filter(Boolean).join(' - ');
  const pets = lerPets(contact.pets)
    .map(({ nome, especie }) => (nome && especie ? `${nome} (${especie})` : nome || especie))
    .join(', ');
  const linhas: Array<[string, string | null]> = [
    ['Time de futebol', contact.time_futebol],
    ['Signo', contact.signo],
    ['Naturalidade', naturalidade],
    ['Tem filhos', contact.tem_filhos == null ? null : contact.tem_filhos ? 'Sim' : 'Não'],
    ['Pets', pets],
    ['Bebidas preferidas', (contact.bebidas_preferidas ?? []).join(', ')],
    ['Gosta de ganhar', contact.presente_preferencia],
    ['Presentes já recebidos', (contact.presentes_recebidos ?? []).join(', ')],
  ];
  const vazio = linhas.every(([, valor]) => !valor);

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm font-medium">
          <div className="flex items-center gap-2">
            <Smile className="h-4 w-4 text-primary" />
            Perfil pessoal
          </div>
          {podeEditar && (
            <Dialog open={aberto} onOpenChange={setAberto}>
              <DialogTrigger asChild>
                <Button variant="ghost" size="sm" className="h-6 px-2 text-xs" aria-label="Editar perfil pessoal">
                  {vazio ? 'Informar' : 'Editar'}
                </Button>
              </DialogTrigger>
              <DialogContent className="max-w-lg max-h-[90vh] overflow-y-auto">
                <DialogHeader>
                  <DialogTitle>Perfil pessoal</DialogTitle>
                  <DialogDescription className="text-xs">
                    Mãe, pai, cônjuge e filhos ficam no cartão Relacionados.
                  </DialogDescription>
                </DialogHeader>
                <PersonalProfileForm contact={contact} onSave={onSave} onClose={() => setAberto(false)} />
              </DialogContent>
            </Dialog>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent>
        {vazio ? (
          <p className="text-xs text-muted-foreground text-center py-4">Nenhum dado pessoal registrado</p>
        ) : (
          <dl className="space-y-2">
            {linhas.map(([rotulo, valor]) => <Linha key={rotulo} rotulo={rotulo} valor={valor} />)}
          </dl>
        )}
      </CardContent>
    </Card>
  );
}
