import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { Helmet } from "react-helmet-async";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { Switch } from "@/components/ui/switch";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Plus, Trash2, Loader2 } from "lucide-react";
import { SmartBackButton } from "@/components/navigation/SmartBackButton";
import {
  usePlaybook,
  useUpsertPlaybook,
  SCENARIO_LABELS,
  SECTION_LABELS,
  type PlaybookScenario,
  type PlaybookSection,
  type PlaybookSectionType,
} from "@/hooks/usePlaybooks";

const SECAO_VAZIA: PlaybookSection = { title: "", type: "talktrack", body: "", items: [] };

/**
 * Criação e edição de playbook. As rotas de criação existiam nos botões de
 * Playbooks (/playbooks/new) mas não estavam registradas, então o CTA caía no
 * detalhe com id "new" e o formulário nunca aparecia.
 */
export default function PlaybookForm() {
  const { id } = useParams<{ id: string }>();
  const editando = !!id;
  const navigate = useNavigate();
  const { data: existente, isLoading } = usePlaybook(id);
  const upsert = useUpsertPlaybook();

  const [nome, setNome] = useState("");
  const [descricao, setDescricao] = useState("");
  const [cenario, setCenario] = useState<PlaybookScenario>("discovery");
  const [estagio, setEstagio] = useState("");
  const [industria, setIndustria] = useState("");
  const [persona, setPersona] = useState("");
  const [tags, setTags] = useState("");
  const [ativo, setAtivo] = useState(true);
  const [secoes, setSecoes] = useState<PlaybookSection[]>([{ ...SECAO_VAZIA }]);

  useEffect(() => {
    if (!existente) return;
    setNome(existente.name);
    setDescricao(existente.description ?? "");
    setCenario(existente.scenario);
    setEstagio(existente.stage_target ?? "");
    setIndustria(existente.industry_target ?? "");
    setPersona(existente.persona_target ?? "");
    setTags(existente.tags.join(", "));
    setAtivo(existente.active);
    setSecoes(existente.content?.sections?.length ? existente.content.sections : [{ ...SECAO_VAZIA }]);
  }, [existente]);

  function atualizarSecao(indice: number, mudanca: Partial<PlaybookSection>) {
    setSecoes(atuais => atuais.map((secao, i) => (i === indice ? { ...secao, ...mudanca } : secao)));
  }

  async function salvar() {
    const salvo = await upsert.mutateAsync({
      id,
      name: nome.trim(),
      description: descricao.trim() || null,
      scenario: cenario,
      stage_target: estagio.trim() || null,
      industry_target: industria.trim() || null,
      persona_target: persona.trim() || null,
      tags: tags.split(",").map(t => t.trim()).filter(Boolean),
      active: ativo,
      content: { sections: secoes.filter(secao => secao.title.trim()) },
    });
    navigate(`/playbooks/${salvo.id}`);
  }

  const podeSalvar = nome.trim().length > 0 && !upsert.isPending;

  if (editando && isLoading) {
    return <div className="container mx-auto px-4 py-12 flex justify-center"><Loader2 className="size-6 animate-spin text-muted-foreground" /></div>;
  }

  return (
    <>
      <Helmet><title>{editando ? "Editar playbook" : "Novo playbook"} | PLAYBOOKS</title></Helmet>

      <div className="container mx-auto px-4 py-6 space-y-6 max-w-3xl">
        <div className="flex items-center justify-between gap-4">
          <SmartBackButton fallback="/playbooks" label="Playbooks" />
        </div>

        <Card>
          <CardHeader><CardTitle>{editando ? "Editar playbook" : "Novo playbook"}</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            <div className="space-y-1.5">
              <Label htmlFor="nome">Nome</Label>
              <Input id="nome" value={nome} onChange={e => setNome(e.target.value)} placeholder="Ex.: Discovery para indústria gráfica" />
            </div>

            <div className="space-y-1.5">
              <Label htmlFor="descricao">Descrição</Label>
              <Textarea id="descricao" value={descricao} onChange={e => setDescricao(e.target.value)} rows={2} placeholder="Quando usar este roteiro" />
            </div>

            <div className="grid gap-4 md:grid-cols-2">
              <div className="space-y-1.5">
                <Label>Cenário</Label>
                <Select value={cenario} onValueChange={valor => setCenario(valor as PlaybookScenario)}>
                  <SelectTrigger><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {Object.entries(SCENARIO_LABELS).map(([valor, rotulo]) => (
                      <SelectItem key={valor} value={valor}>{rotulo}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="estagio">Estágio alvo</Label>
                <Input id="estagio" value={estagio} onChange={e => setEstagio(e.target.value)} placeholder="Ex.: opportunity" />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="industria">Indústria alvo</Label>
                <Input id="industria" value={industria} onChange={e => setIndustria(e.target.value)} placeholder="Ex.: gráfica" />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="persona">Persona alvo</Label>
                <Input id="persona" value={persona} onChange={e => setPersona(e.target.value)} placeholder="Ex.: diretor de marketing" />
              </div>
            </div>

            <div className="space-y-1.5">
              <Label htmlFor="tags">Tags (separadas por vírgula)</Label>
              <Input id="tags" value={tags} onChange={e => setTags(e.target.value)} placeholder="discovery, brindes" />
            </div>

            <div className="flex items-center gap-2">
              <Switch id="ativo" checked={ativo} onCheckedChange={setAtivo} />
              <Label htmlFor="ativo">Ativo (aparece na lista e nas sugestões)</Label>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between">
            <CardTitle>Seções</CardTitle>
            <Button size="sm" variant="outline" onClick={() => setSecoes(atuais => [...atuais, { ...SECAO_VAZIA }])}>
              <Plus className="size-4 mr-1" /> Seção
            </Button>
          </CardHeader>
          <CardContent className="space-y-4">
            {secoes.map((secao, indice) => (
              <div key={indice} className="border rounded-lg p-4 space-y-3">
                <div className="flex flex-wrap items-end gap-3">
                  <div className="flex-1 min-w-[180px] space-y-1.5">
                    <Label>Título</Label>
                    <Input value={secao.title} onChange={e => atualizarSecao(indice, { title: e.target.value })} placeholder="Ex.: Abertura" />
                  </div>
                  <div className="w-[180px] space-y-1.5">
                    <Label>Tipo</Label>
                    <Select value={secao.type} onValueChange={valor => atualizarSecao(indice, { type: valor as PlaybookSectionType })}>
                      <SelectTrigger><SelectValue /></SelectTrigger>
                      <SelectContent>
                        {Object.entries(SECTION_LABELS).map(([valor, rotulo]) => (
                          <SelectItem key={valor} value={valor}>{rotulo}</SelectItem>
                        ))}
                      </SelectContent>
                    </Select>
                  </div>
                  <Button
                    size="icon"
                    variant="ghost"
                    aria-label="Remover seção"
                    disabled={secoes.length === 1}
                    onClick={() => setSecoes(atuais => atuais.filter((_, i) => i !== indice))}
                  >
                    <Trash2 className="size-4 text-destructive" />
                  </Button>
                </div>
                <div className="space-y-1.5">
                  <Label>Conteúdo</Label>
                  <Textarea value={secao.body} onChange={e => atualizarSecao(indice, { body: e.target.value })} rows={3} />
                </div>
                <div className="space-y-1.5">
                  <Label>Itens (um por linha)</Label>
                  <Textarea
                    value={secao.items.join("\n")}
                    onChange={e => atualizarSecao(indice, { items: e.target.value.split("\n").map(item => item.trim()).filter(Boolean) })}
                    rows={3}
                  />
                </div>
              </div>
            ))}
          </CardContent>
        </Card>

        <div className="flex justify-end gap-2">
          <Button variant="outline" onClick={() => navigate("/playbooks")}>Cancelar</Button>
          <Button onClick={salvar} disabled={!podeSalvar}>
            {upsert.isPending && <Loader2 className="size-4 mr-2 animate-spin" />}
            {editando ? "Salvar alterações" : "Criar playbook"}
          </Button>
        </div>
      </div>
    </>
  );
}
