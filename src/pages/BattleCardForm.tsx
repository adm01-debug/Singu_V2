import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { Helmet } from "react-helmet-async";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { Switch } from "@/components/ui/switch";
import { Plus, Trash2, Loader2 } from "lucide-react";
import { SmartBackButton } from "@/components/navigation/SmartBackButton";
import {
  useBattleCard,
  useUpsertBattleCard,
  type BattleCardItem,
  type ProofPoint,
} from "@/hooks/useBattleCards";

const ITEM_VAZIO: BattleCardItem = { title: "", detail: "" };
const PROVA_VAZIA: ProofPoint = { client: "", result: "" };

type CampoItens = "our_strengths" | "their_strengths" | "weaknesses";

const BLOCOS: Array<{ campo: CampoItens; titulo: string; descricao: string }> = [
  { campo: "our_strengths", titulo: "Nossos pontos fortes", descricao: "O que jogamos a favor contra este concorrente" },
  { campo: "their_strengths", titulo: "Pontos fortes deles", descricao: "O que o concorrente faz melhor" },
  { campo: "weaknesses", titulo: "Fraquezas deles", descricao: "Onde o concorrente falha e podemos explorar" },
];

/**
 * Criação e edição de battle card. O CTA "Novo battle card" de Playbooks
 * apontava para /playbooks/battle-cards/new, rota inexistente: caía no detalhe
 * com id "new". useUpsertBattleCard e useDeleteBattleCard não tinham consumidor.
 */
export default function BattleCardForm() {
  const { id } = useParams<{ id: string }>();
  const editando = !!id;
  const navigate = useNavigate();
  const { data: existente, isLoading } = useBattleCard(id);
  const upsert = useUpsertBattleCard();

  const [nome, setNome] = useState("");
  const [logo, setLogo] = useState("");
  const [resumo, setResumo] = useState("");
  const [preco, setPreco] = useState("");
  const [temas, setTemas] = useState("");
  const [armadilhas, setArmadilhas] = useState("");
  const [ativo, setAtivo] = useState(true);
  const [itens, setItens] = useState<Record<CampoItens, BattleCardItem[]>>({
    our_strengths: [{ ...ITEM_VAZIO }],
    their_strengths: [{ ...ITEM_VAZIO }],
    weaknesses: [{ ...ITEM_VAZIO }],
  });
  const [provas, setProvas] = useState<ProofPoint[]>([{ ...PROVA_VAZIA }]);

  useEffect(() => {
    if (!existente) return;
    setNome(existente.competitor_name);
    setLogo(existente.competitor_logo_url ?? "");
    setResumo(existente.summary ?? "");
    setPreco(existente.pricing_comparison ?? "");
    setTemas(existente.win_themes.join("\n"));
    setArmadilhas(existente.landmines.join("\n"));
    setAtivo(existente.active);
    setItens({
      our_strengths: existente.our_strengths.length ? existente.our_strengths : [{ ...ITEM_VAZIO }],
      their_strengths: existente.their_strengths.length ? existente.their_strengths : [{ ...ITEM_VAZIO }],
      weaknesses: existente.weaknesses.length ? existente.weaknesses : [{ ...ITEM_VAZIO }],
    });
    setProvas(existente.proof_points.length ? existente.proof_points : [{ ...PROVA_VAZIA }]);
  }, [existente]);

  function atualizarItem(campo: CampoItens, indice: number, mudanca: Partial<BattleCardItem>) {
    setItens(atuais => ({
      ...atuais,
      [campo]: atuais[campo].map((item, i) => (i === indice ? { ...item, ...mudanca } : item)),
    }));
  }

  const linhas = (texto: string) => texto.split("\n").map(linha => linha.trim()).filter(Boolean);

  async function salvar() {
    const salvo = await upsert.mutateAsync({
      id,
      competitor_name: nome.trim(),
      competitor_logo_url: logo.trim() || null,
      summary: resumo.trim() || null,
      pricing_comparison: preco.trim() || null,
      win_themes: linhas(temas),
      landmines: linhas(armadilhas),
      active: ativo,
      our_strengths: itens.our_strengths.filter(item => item.title.trim()),
      their_strengths: itens.their_strengths.filter(item => item.title.trim()),
      weaknesses: itens.weaknesses.filter(item => item.title.trim()),
      proof_points: provas.filter(prova => prova.client.trim()),
      version: existente?.version ?? 1,
    });
    navigate(`/playbooks/battle-cards/${salvo.id}`);
  }

  const podeSalvar = nome.trim().length > 0 && !upsert.isPending;

  if (editando && isLoading) {
    return <div className="container mx-auto px-4 py-12 flex justify-center"><Loader2 className="size-6 animate-spin text-muted-foreground" /></div>;
  }

  return (
    <>
      <Helmet><title>{editando ? "Editar battle card" : "Novo battle card"} | PLAYBOOKS</title></Helmet>

      <div className="container mx-auto px-4 py-6 space-y-6 max-w-3xl">
        <div className="flex items-center justify-between gap-4">
          <SmartBackButton fallback="/playbooks" label="Playbooks" />
        </div>

        <Card>
          <CardHeader><CardTitle>{editando ? "Editar battle card" : "Novo battle card"}</CardTitle></CardHeader>
          <CardContent className="space-y-4">
            <div className="space-y-1.5">
              <Label htmlFor="nome">Concorrente</Label>
              <Input id="nome" value={nome} onChange={e => setNome(e.target.value)} placeholder="Ex.: Brindes Express" />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="logo">URL do logo</Label>
              <Input id="logo" value={logo} onChange={e => setLogo(e.target.value)} placeholder="https://…" />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="resumo">Resumo</Label>
              <Textarea id="resumo" value={resumo} onChange={e => setResumo(e.target.value)} rows={2} placeholder="Quem é, porte, onde aparece" />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="preco">Comparativo de preço</Label>
              <Textarea id="preco" value={preco} onChange={e => setPreco(e.target.value)} rows={2} placeholder="Como o preço dele se posiciona contra o nosso" />
            </div>
            <div className="grid gap-4 md:grid-cols-2">
              <div className="space-y-1.5">
                <Label htmlFor="temas">Temas de vitória (um por linha)</Label>
                <Textarea id="temas" value={temas} onChange={e => setTemas(e.target.value)} rows={3} />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="armadilhas">Armadilhas (uma por linha)</Label>
                <Textarea id="armadilhas" value={armadilhas} onChange={e => setArmadilhas(e.target.value)} rows={3} />
              </div>
            </div>
            <div className="flex items-center gap-2">
              <Switch id="ativo" checked={ativo} onCheckedChange={setAtivo} />
              <Label htmlFor="ativo">Ativo</Label>
            </div>
          </CardContent>
        </Card>

        {BLOCOS.map(bloco => (
          <Card key={bloco.campo}>
            <CardHeader className="flex flex-row items-center justify-between">
              <div>
                <CardTitle className="text-base">{bloco.titulo}</CardTitle>
                <p className="text-xs text-muted-foreground mt-1">{bloco.descricao}</p>
              </div>
              <Button
                size="sm"
                variant="outline"
                onClick={() => setItens(atuais => ({ ...atuais, [bloco.campo]: [...atuais[bloco.campo], { ...ITEM_VAZIO }] }))}
              >
                <Plus className="size-4 mr-1" /> Item
              </Button>
            </CardHeader>
            <CardContent className="space-y-3">
              {itens[bloco.campo].map((item, indice) => (
                <div key={indice} className="flex flex-wrap items-end gap-3">
                  <div className="w-[200px] space-y-1.5">
                    <Label>Título</Label>
                    <Input value={item.title} onChange={e => atualizarItem(bloco.campo, indice, { title: e.target.value })} />
                  </div>
                  <div className="flex-1 min-w-[200px] space-y-1.5">
                    <Label>Detalhe</Label>
                    <Input value={item.detail} onChange={e => atualizarItem(bloco.campo, indice, { detail: e.target.value })} />
                  </div>
                  <Button
                    size="icon"
                    variant="ghost"
                    aria-label="Remover item"
                    disabled={itens[bloco.campo].length === 1}
                    // A remocao de um item e um callback de click que atualiza estado funcional:
                    // o aninhamento esta na JSX do formulario, nao ha efeito colateral a isolar.
                    // eslint-disable-next-line sonarjs/no-nested-functions
                    onClick={() => setItens(atuais => ({ ...atuais, [bloco.campo]: atuais[bloco.campo].filter((_, i) => i !== indice) }))}
                  >
                    <Trash2 className="size-4 text-destructive" />
                  </Button>
                </div>
              ))}
            </CardContent>
          </Card>
        ))}

        <Card>
          <CardHeader className="flex flex-row items-center justify-between">
            <CardTitle className="text-base">Provas sociais</CardTitle>
            <Button size="sm" variant="outline" onClick={() => setProvas(atuais => [...atuais, { ...PROVA_VAZIA }])}>
              <Plus className="size-4 mr-1" /> Prova
            </Button>
          </CardHeader>
          <CardContent className="space-y-3">
            {provas.map((prova, indice) => (
              <div key={indice} className="flex flex-wrap items-end gap-3">
                <div className="w-[200px] space-y-1.5">
                  <Label>Cliente</Label>
                  <Input value={prova.client} onChange={e => setProvas(atuais => atuais.map((p, i) => (i === indice ? { ...p, client: e.target.value } : p)))} />
                </div>
                <div className="flex-1 min-w-[200px] space-y-1.5">
                  <Label>Resultado</Label>
                  <Input value={prova.result} onChange={e => setProvas(atuais => atuais.map((p, i) => (i === indice ? { ...p, result: e.target.value } : p)))} />
                </div>
                <Button
                  size="icon"
                  variant="ghost"
                  aria-label="Remover prova"
                  disabled={provas.length === 1}
                  onClick={() => setProvas(atuais => atuais.filter((_, i) => i !== indice))}
                >
                  <Trash2 className="size-4 text-destructive" />
                </Button>
              </div>
            ))}
          </CardContent>
        </Card>

        <div className="flex justify-end gap-2">
          <Button variant="outline" onClick={() => navigate("/playbooks")}>Cancelar</Button>
          <Button onClick={salvar} disabled={!podeSalvar}>
            {upsert.isPending && <Loader2 className="size-4 mr-2 animate-spin" />}
            {editando ? "Salvar alterações" : "Criar battle card"}
          </Button>
        </div>
      </div>
    </>
  );
}
