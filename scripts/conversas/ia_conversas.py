"""Etapa de IA (opcional, só com --ia-executar): pessoas sem resposta determinística, via Message Batches.

Dois níveis, ambos pela Batch API (metade do preço) com saída estruturada (JSON):
  1º claude-haiku-5-5 em todos os casos com texto escrito pela pessoa e sem empresa alta/média;
  2º claude-sonnet-5-5 só nos difíceis: Haiku sem resposta ou com confiança baixa, conflito entre fontes no
     determinístico, ou empresa que não casa de forma única (ex.: unidades do mesmo sistema cooperativo).
Teto duro: antes de enviar cada lote, estima o custo (entrada pelo tamanho do trecho; saída pelo esperado; depois
do 1º lote pago, pelos caracteres/token e saída medidos, com folga) e aborta se o total — somando o que a pasta já
pagou em rodadas anteriores (gasto.json) — passaria do teto (padrão US$ 15). O custo real vem do `usage`.
A resposta vira evidência fraca: Haiku sozinho fica em baixa (média só se outra fonte concordar); Sonnet chega
no máximo a média; alta só com fonte determinística concordando (regra em conversas_consolida.py).
Chave: só ANTHROPIC_API_KEY do ambiente (nunca impressa). Cache das respostas em --pasta-ia (não repaga).
"""
from __future__ import annotations

import hashlib
import json
import sys
import time
from pathlib import Path

MODELOS = {"haiku": "claude-haiku-5-5", "sonnet": "claude-sonnet-5-5"}
FLASH = "deepseek-ai/DeepSeek-V4.1-Flash"  # provedor "copilot" (ia_copilot.py): portão local, um modelo só
# US$ por milhão de tokens (tabela da API, 2026-11-03); Batch API cobra metade. O Flash não tem Batch: preço do
# portão (0,02 / 0,60) dobrado aqui porque custo_estimado/custo_real dividem por 2.
PRECO = {"claude-haiku-5-5": (0.10, 0.50), "claude-sonnet-5-5": (2.00, 10.00), FLASH: (0.04, 1.20)}
SAIDA_ESPERADA = {"claude-haiku-5-5": 400, "claude-sonnet-5-5": 600, FLASH: 400}  # tokens, com o raciocínio em esforço baixo
MAX_TOKENS = {"claude-haiku-5-5": 2048, "claude-sonnet-5-5": 4096, FLASH: 2048}
CHARS_POR_TOKEN = 3.0  # conservador para PT-BR
INSTRUCAO = (
    "Abaixo está um trecho escrito por um cliente B2B (e-mail ou WhatsApp) para uma empresa de brindes. "
    "Diga, só com base no trecho, o nome da pessoa que escreveu, a empresa onde ela trabalha e o cargo dela. "
    "Campo que o trecho não diz fica vazio; não invente nem deduza do domínio de e-mail. A empresa é a do "
    "cliente, nunca a Promo Brindes. Se for cooperativa (Sicoob, Sicredi, Unicred, Cresol...), escreva o nome "
    "da cooperativa e, se aparecer, o número ou a cidade do posto (PA). 'prova' é a frase curta do trecho que "
    "sustenta a resposta (até 80 caracteres).")
ESQUEMA = {"type": "object", "additionalProperties": False,
           "required": ["nome", "empresa", "cargo", "prova", "confianca"],
           "properties": {"nome": {"type": "string"}, "empresa": {"type": "string"}, "cargo": {"type": "string"},
                          "prova": {"type": "string"}, "confianca": {"type": "string", "enum": ["alta", "media", "baixa", "nenhuma"]}}}


class TetoExcedido(RuntimeError):
    pass


def chave_caso(pessoa: tuple, trecho: str, modelo: str) -> str:
    return hashlib.sha256(f"{modelo}|{pessoa[0]}:{pessoa[1]}|{trecho}".encode()).hexdigest()[:32]


def requisicao(custom_id: str, modelo: str, trecho: str, instrucao: str = INSTRUCAO, esquema: dict = ESQUEMA) -> dict:
    return {"custom_id": custom_id, "params": {
        "model": modelo, "max_tokens": MAX_TOKENS[modelo], "output_config": {"effort": "low", "format": {"type": "json_schema", "schema": esquema}},
        "system": instrucao, "messages": [{"role": "user", "content": f"<trecho>\n{trecho}\n</trecho>"}]}}


def custo_estimado(modelo: str, trechos: list[str], instrucao: str = INSTRUCAO, saida: dict | None = None) -> float:
    pin, pout = PRECO[modelo]
    t_in = sum(len(t) + len(instrucao) + 300 for t in trechos) / CHARS_POR_TOKEN
    tab = saida or SAIDA_ESPERADA
    return (t_in * pin + len(trechos) * tab.get(modelo, tab.get(MODELOS["haiku"], 400)) * pout) / 1e6 / 2


def custo_real(modelo: str, t_in: int, t_out: int) -> float:
    pin, pout = PRECO[modelo]
    return (t_in * pin + t_out * pout) / 1e6 / 2


class EtapaIA:
    """Gasto fica em <pasta>/gasto.json e soma entre rodadas: o teto vale para tudo o que a pasta já pagou.
    Lote enviado e não recolhido (processo interrompido, lote cancelado) é recolhido antes de enviar outro.
    Resposta que não veio (cancelada, expirada, erro) não entra no cache: vai de novo na próxima rodada.
    A estimativa usa caracteres/token e saída por caso medidos nos lotes já pagos, quando houver."""

    def __init__(self, cliente, pasta: Path, teto_usd: float = 15.0, espera_s: int = 60,
                 instrucao: str = INSTRUCAO, esquema: dict = ESQUEMA, saida: dict | None = None):
        self.cli, self.pasta, self.teto, self.espera = cliente, Path(pasta), teto_usd, espera_s
        self.instrucao, self.esquema, self.saida = instrucao, esquema, saida
        self.pasta.mkdir(parents=True, exist_ok=True)
        self.arq_cache = self.pasta / "respostas.jsonl"
        self.arq_gasto = self.pasta / "gasto.json"
        self.cache: dict[str, dict] = {}
        if self.arq_cache.exists():
            for linha in self.arq_cache.read_text(encoding="utf-8").splitlines():
                r = json.loads(linha)
                self.cache[r["id"]] = r
        self.gasto = {n: {"usd": 0.0, "in": 0, "out": 0, "chars": 0, "respostas": 0, "casos": 0, "erros": 0, "nao_vieram": 0,
                          "do_cache": 0}
                      for n in MODELOS}
        if self.arq_gasto.exists():
            for n, g in json.loads(self.arq_gasto.read_text()).items():
                self.gasto[n].update({k: g.get(k, 0) for k in ("usd", "in", "out", "chars", "respostas")})

    def _modelo(self, nivel: str) -> str:
        """Modelo do nível; com o provedor copilot é sempre o Flash (o cliente diz qual em `modelo_real`)."""
        return getattr(self.cli, "modelo_real", None) or MODELOS[nivel]

    def total_gasto(self) -> float:
        return sum(g["usd"] for g in self.gasto.values())

    def estimar(self, nivel: str, trechos: list[str]) -> float:
        """Custo do lote: medido (chars/token e saída por resposta dos lotes já pagos, com 15% de folga) ou tabela."""
        modelo = self._modelo(nivel)
        med = [g for g in self.gasto.values() if g["in"] and g["chars"] and g["respostas"]]
        if not med:
            return custo_estimado(modelo, trechos, self.instrucao, self.saida)
        cpt = min(g["chars"] / g["in"] for g in med) / 1.15
        out = max(max(g["out"] / g["respostas"] for g in med) * 1.5, 100)
        pin, pout = PRECO[modelo]
        t_in = sum(len(t) + len(self.instrucao) + 300 for t in trechos) / cpt
        return (t_in * pin + len(trechos) * out * pout) / 1e6 / 2

    def _recolher(self, nivel: str, lote_id: str, chars_por_id: dict[str, int]) -> None:
        modelo, g = self._modelo(nivel), self.gasto[nivel]
        in0, out0 = g["in"], g["out"]
        with self.arq_cache.open("a", encoding="utf-8") as f:
            for r in self.cli.messages.batches.results(lote_id):
                if r.result.type != "succeeded":  # cancelada, expirada ou erro da API: não paga, vai de novo
                    g["nao_vieram"] += 1
                    continue
                msg = r.result.message
                g["in"] += msg.usage.input_tokens
                g["out"] += msg.usage.output_tokens
                g["respostas"] += 1
                g["chars"] += chars_por_id.get(r.custom_id, 0)
                reg = {"id": r.custom_id, "modelo": modelo, "ok": False}
                texto = next((b.text for b in msg.content if b.type == "text"), "")
                if msg.stop_reason not in ("refusal", "max_tokens") and texto:
                    try:
                        reg.update(json.loads(texto), ok=True)
                    except json.JSONDecodeError:
                        pass
                if not reg["ok"]:
                    g["erros"] += 1
                if r.custom_id not in self.cache:
                    self.cache[r.custom_id] = reg
                    f.write(json.dumps(reg, ensure_ascii=False) + "\n")
        g["usd"] += custo_real(modelo, g["in"] - in0, g["out"] - out0)
        self.arq_gasto.write_text(json.dumps(self.gasto))

    def _esperar_e_recolher(self, nivel: str, chars_por_id: dict[str, int]) -> None:
        arq = self.pasta / f"lote_{nivel}.json"
        info = json.loads(arq.read_text()) if arq.exists() else {}
        if not info.get("id") or info.get("recolhido"):
            return
        while self.cli.messages.batches.retrieve(info["id"]).processing_status != "ended":
            time.sleep(self.espera)
        self._recolher(nivel, info["id"], chars_por_id)
        arq.write_text(json.dumps({**info, "recolhido": True}))

    def rodar(self, nivel: str, casos: dict[tuple, str]) -> dict[tuple, dict]:
        """casos: pessoa -> trecho. Devolve pessoa -> resposta (dict do ESQUEMA).
        Provedor de um modelo só (copilot): o 2º nível não roda — repetir o mesmo modelo não acrescenta prova."""
        if getattr(self.cli, "um_nivel", False) and nivel != "haiku":
            return {}
        modelo = self._modelo(nivel)
        ids = {chave_caso(p, t, modelo): p for p, t in casos.items()}
        chars = {i: len(casos[p]) + len(self.instrucao) + 300 for i, p in ids.items()}
        self._esperar_e_recolher(nivel, chars)  # lote de uma rodada interrompida
        novos = {i: casos[p] for i, p in ids.items() if i not in self.cache}
        self.gasto[nivel]["do_cache"] = len(ids) - len(novos)
        if novos:
            est = self.estimar(nivel, list(novos.values()))
            if self.total_gasto() + est > self.teto:
                raise TetoExcedido(f"lote {nivel} estimado em US$ {est:.2f}; gasto até agora US$ {self.total_gasto():.2f}; teto US$ {self.teto:.2f}")
            lote = self.cli.messages.batches.create(requests=[requisicao(i, modelo, t, self.instrucao, self.esquema)
                                                                     for i, t in novos.items()])
            print(f"IA {nivel}: {len(novos)} casos, estimativa US$ {est:.2f} (gasto até agora US$ {self.total_gasto():.2f}, "
                  f"teto US$ {self.teto:.2f})", file=sys.stderr, flush=True)
            (self.pasta / f"lote_{nivel}.json").write_text(json.dumps({"id": lote.id, "casos": len(novos), "estimado_usd": round(est, 4)}))
            self._esperar_e_recolher(nivel, chars)
        self.gasto[nivel]["casos"] = len(ids)
        return {p: self.cache[i] for i, p in ids.items() if self.cache.get(i, {}).get("ok")}
