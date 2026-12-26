import { useState } from 'react';
import { Textarea } from '@/components/ui/textarea';
import type { ContactSensitivePersonalData, SensitivePersonalDataUpdate } from '@/hooks/useContactPersonalData';
import { ConsentedDataCard, ConsentedForm, type Consentimento } from './ConsentedDataCard';
import { Campo, Linha } from './PersonalProfileFields';
import { linhasParaLista, textoOuNulo } from './personalProfile';

interface Props {
  data: ContactSensitivePersonalData | null;
  podeEditar: boolean;
  onSave: (dados: SensitivePersonalDataUpdate) => Promise<boolean>;
}

const lerConsentimento = (data: Props['data']): Consentimento => ({
  em: data?.saude_consentimento_em ?? null,
  forma: data?.saude_consentimento_forma ?? null,
  evidencia: data?.saude_consentimento_evidencia ?? null,
});

const temSaude = (data: Props['data']) =>
  !!(data?.saude_alergias?.length || data?.saude_restricoes_alimentares?.length || data?.saude_observacoes);

function HealthForm({ data, onSave, onClose }: Omit<Props, 'podeEditar'> & { onClose: () => void }) {
  const [alergias, setAlergias] = useState((data?.saude_alergias ?? []).join('\n'));
  const [restricoes, setRestricoes] = useState((data?.saude_restricoes_alimentares ?? []).join('\n'));
  const [observacoes, setObservacoes] = useState(data?.saude_observacoes ?? '');

  const gravar = (consentimento: Consentimento, apagar = false) => onSave({
    saude_alergias: apagar ? [] : linhasParaLista(alergias),
    saude_restricoes_alimentares: apagar ? [] : linhasParaLista(restricoes),
    saude_observacoes: apagar ? null : textoOuNulo(observacoes),
    saude_consentimento_em: consentimento.em,
    saude_consentimento_forma: consentimento.forma,
    saude_consentimento_evidencia: consentimento.evidencia,
  });

  return (
    <ConsentedForm
      consentimento={lerConsentimento(data)}
      temDado={[alergias, restricoes, observacoes].some((v) => v.trim())}
      temRegistro={temSaude(data)}
      onSalvar={(c) => gravar(c)}
      onApagar={(c) => gravar(c, true)}
      onClose={onClose}
    >
      <Campo id="saude-alergias" rotulo="Alergias (uma por linha)">
        <Textarea id="saude-alergias" className="min-h-[60px] text-sm" value={alergias} onChange={(e) => setAlergias(e.target.value)} />
      </Campo>
      <Campo id="saude-restricoes" rotulo="Restrições alimentares (uma por linha)">
        <Textarea id="saude-restricoes" className="min-h-[60px] text-sm" value={restricoes} onChange={(e) => setRestricoes(e.target.value)} />
      </Campo>
      <Campo id="saude-observacoes" rotulo="Observações de saúde">
        <Textarea id="saude-observacoes" className="min-h-[60px] text-sm" value={observacoes} onChange={(e) => setObservacoes(e.target.value)} />
      </Campo>
    </ConsentedForm>
  );
}

export function HealthDataCard({ data, podeEditar, onSave }: Props) {
  return (
    <ConsentedDataCard
      titulo="Saúde e alimentação"
      temRegistro={temSaude(data)}
      consentimento={lerConsentimento(data)}
      podeEditar={podeEditar}
      formulario={(fechar) => <HealthForm data={data} onSave={onSave} onClose={fechar} />}
    >
      <Linha rotulo="Alergias" valor={(data?.saude_alergias ?? []).join(', ')} />
      <Linha rotulo="Restrições alimentares" valor={(data?.saude_restricoes_alimentares ?? []).join(', ')} />
      <Linha rotulo="Observações" valor={data?.saude_observacoes} />
    </ConsentedDataCard>
  );
}
