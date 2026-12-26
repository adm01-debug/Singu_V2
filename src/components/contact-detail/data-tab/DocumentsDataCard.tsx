import { useState } from 'react';
import { Input } from '@/components/ui/input';
import type { ContactSensitivePersonalData, SensitivePersonalDataUpdate } from '@/hooks/useContactPersonalData';
import { ConsentedDataCard, ConsentedForm, type Consentimento } from './ConsentedDataCard';
import { Campo, Linha, SelectOpcional } from './PersonalProfileFields';
import { OPCOES_UF, formatarDataSemFuso, textoOuNulo } from './personalProfile';

interface Props {
  data: ContactSensitivePersonalData | null;
  podeEditar: boolean;
  onSave: (dados: SensitivePersonalDataUpdate) => Promise<boolean>;
}

const lerConsentimento = (data: Props['data']): Consentimento => ({
  em: data?.documentos_consentimento_em ?? null,
  forma: data?.documentos_consentimento_forma ?? null,
  evidencia: data?.documentos_consentimento_evidencia ?? null,
});

const temDocumento = (data: Props['data']) => !!(data?.rg_numero || data?.rg_orgao_emissor || data?.rg_uf
  || data?.cnh_numero || data?.cnh_categoria || data?.cnh_validade);

function DocumentsForm({ data, onSave, onClose }: Omit<Props, 'podeEditar'> & { onClose: () => void }) {
  const [rg, setRg] = useState(data?.rg_numero ?? '');
  const [orgao, setOrgao] = useState(data?.rg_orgao_emissor ?? '');
  const [uf, setUf] = useState(data?.rg_uf ?? '');
  const [cnh, setCnh] = useState(data?.cnh_numero ?? '');
  const [categoria, setCategoria] = useState(data?.cnh_categoria ?? '');
  const [validade, setValidade] = useState(data?.cnh_validade ?? '');

  const gravar = (consentimento: Consentimento, apagar = false) => onSave({
    rg_numero: apagar ? null : textoOuNulo(rg),
    rg_orgao_emissor: apagar ? null : textoOuNulo(orgao),
    rg_uf: apagar ? null : uf || null,
    cnh_numero: apagar ? null : textoOuNulo(cnh),
    cnh_categoria: apagar ? null : textoOuNulo(categoria.toUpperCase()),
    cnh_validade: apagar ? null : validade || null,
    documentos_consentimento_em: consentimento.em,
    documentos_consentimento_forma: consentimento.forma,
    documentos_consentimento_evidencia: consentimento.evidencia,
  });

  return (
    <ConsentedForm
      consentimento={lerConsentimento(data)}
      temDado={[rg, orgao, uf, cnh, categoria, validade].some((v) => v.trim())}
      temRegistro={temDocumento(data)}
      onSalvar={(c) => gravar(c)}
      onApagar={(c) => gravar(c, true)}
      onClose={onClose}
    >
      <div className="grid grid-cols-2 gap-2">
        <Campo id="doc-rg" rotulo="Número do RG">
          <Input id="doc-rg" className="h-8" value={rg} onChange={(e) => setRg(e.target.value)} />
        </Campo>
        <Campo id="doc-orgao" rotulo="Órgão emissor">
          <Input id="doc-orgao" className="h-8" value={orgao} onChange={(e) => setOrgao(e.target.value)} placeholder="SSP" />
        </Campo>
        <Campo id="doc-uf" rotulo="Estado do RG">
          <SelectOpcional id="doc-uf" valor={uf} onChange={setUf} opcoes={OPCOES_UF} />
        </Campo>
        <Campo id="doc-cnh" rotulo="Número da CNH">
          <Input id="doc-cnh" className="h-8" value={cnh} onChange={(e) => setCnh(e.target.value)} />
        </Campo>
        <Campo id="doc-categoria" rotulo="Categoria da CNH">
          <Input id="doc-categoria" className="h-8" value={categoria} onChange={(e) => setCategoria(e.target.value)} placeholder="AB" />
        </Campo>
        <Campo id="doc-validade" rotulo="Validade da CNH">
          <Input id="doc-validade" type="date" className="h-8" value={validade} onChange={(e) => setValidade(e.target.value)} />
        </Campo>
      </div>
    </ConsentedForm>
  );
}

export function DocumentsDataCard({ data, podeEditar, onSave }: Props) {
  const orgao = [data?.rg_orgao_emissor, data?.rg_uf].filter(Boolean).join('/');

  return (
    <ConsentedDataCard
      titulo="Documentos"
      temRegistro={temDocumento(data)}
      consentimento={lerConsentimento(data)}
      podeEditar={podeEditar}
      formulario={(fechar) => <DocumentsForm data={data} onSave={onSave} onClose={fechar} />}
    >
      <Linha rotulo="RG" valor={data?.rg_numero} />
      <Linha rotulo="Órgão emissor" valor={orgao} />
      <Linha rotulo="CNH" valor={data?.cnh_numero} />
      <Linha rotulo="Categoria" valor={data?.cnh_categoria} />
      <Linha rotulo="Validade da CNH" valor={data?.cnh_validade ? formatarDataSemFuso(data.cnh_validade) : null} />
    </ConsentedDataCard>
  );
}
