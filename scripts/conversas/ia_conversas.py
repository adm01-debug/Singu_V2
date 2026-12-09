"""Etapa de IA (opcional, só com --ia-executar): pessoas sem resposta determinística, via Message Batches.

Dois níveis, ambos pela Batch API (metade do preço) com saída estruturada (JSON):
  1º claude-haiku-5-5 em todos os casos com texto escrito pela pessoa e sem empresa alta/média;
  2º claude-sonnet-5-5 só nos difíceis: Haiku sem resposta ou com confiança baixa, conflito entre fontes no
     determinístico, ou empresa que não casa de forma única (ex.: unidades do mesmo sistema cooperativo).
Teto duro: antes de enviar cada lote, estima o custo (entrada pelo tamanho do trecho; saída pelo esperado) e
aborta se o total passaria do teto (padrão US$ 15). O custo real vem do `usage` de cada resposta.
A resposta vira evidência fraca: Haiku sozinho fica em baixa (média só se outra fonte concordar); Sonnet chega
no máximo a média; alta só com fonte determinística concordando (regra em conversas_consolida.py).
Chave: só ANTHROPIC_API_KEY do ambiente (nunca impressa). Cache das respostas em --pasta-ia (não repaga).
"""
from __future__ import annotations

import hashlib
import json
import time
from pathlib import Path

MODELOS = {"haiku": "claude-haiku-5-5", "sonnet": "claude-sonnet-5-5"}
# US$ por milhão de tokens (tabela da API, 2026-11-03); Batch API cobra metade.
PRECO = {"claude-haiku-5-5": (0.10, 0.50), "claude-sonnet-5-5": (2.00, 10.00)}
SAIDA_ESPERADA = {"claude-haiku-5-5": 400, "claude-sonnet-5-5": 600}  # tokens, com o raciocínio em esforço baixo
MAX_TOKENS = {"claude-haiku-5-5": 2048, "claude-sonnet-5-5": 4096}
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


def requisicao(custom_id: str, modelo: str, trecho: str) -> dict:
    return {"custom_id": custom_id, "params": {
        "model": modelo, "max_tokens": MAX_TOKENS[modelo], "output_config": {"effort": "low", "format": {"type": "json_schema", "schema": ESQUEMA}},
        "system": INSTRUCAO, "messages": [{"role": "user", "content": f"<trecho>\n{trecho}\n</trecho>"}]}}


def custo_estimado(modelo: str, trechos: list[str]) -> float:
    pin, pout = PRECO[modelo]
    t_in = sum(len(t) + len(INSTRUCAO) + 300 for t in trechos) / CHARS_POR_TOKEN
    return (t_in * pin + len(trechos) * SAIDA_ESPERADA[modelo] * pout) / 1e6 / 2


def custo_real(modelo: str, t_in: int, t_out: int) -> float:
    pin, pout = PRECO[modelo]
    return (t_in * pin + t_out * pout) / 1e6 / 2


class EtapaIA:
    def __init__(self, cliente, pasta: Path, teto_usd: float = 15.0, espera_s: int = 60):
        self.cli, self.pasta, self.teto, self.espera = cliente, Path(pasta), teto_usd, espera_s
        self.pasta.mkdir(parents=True, exist_ok=True)
        self.arq_cache = self.pasta / "respostas.jsonl"
        self.cache: dict[str, dict] = {}
        if self.arq_cache.exists():
            for linha in self.arq_cache.read_text(encoding="utf-8").splitlines():
                r = json.loads(linha)
                self.cache[r["id"]] = r
        self.gasto = {"haiku": {"usd": 0.0, "in": 0, "out": 0, "casos": 0, "erros": 0, "do_cache": 0},
                      "sonnet": {"usd": 0.0, "in": 0, "out": 0, "casos": 0, "erros": 0, "do_cache": 0}}

    def total_gasto(self) -> float:
        return sum(g["usd"] for g in self.gasto.values())

    def rodar(self, nivel: str, casos: dict[tuple, str]) -> dict[tuple, dict]:
        """casos: pessoa -> trecho. Devolve pessoa -> resposta (dict do ESQUEMA)."""
        modelo = MODELOS[nivel]
        ids = {chave_caso(p, t, modelo): p for p, t in casos.items()}
        novos = {i: casos[p] for i, p in ids.items() if i not in self.cache}
        self.gasto[nivel]["do_cache"] = len(ids) - len(novos)
        if novos:
            est = custo_estimado(modelo, list(novos.values()))
            if self.total_gasto() + est > self.teto:
                raise TetoExcedido(f"lote {nivel} estimado em US$ {est:.2f}; gasto até agora US$ {self.total_gasto():.2f}; teto US$ {self.teto:.2f}")
            lote = self.cli.messages.batches.create(requests=[requisicao(i, modelo, t) for i, t in novos.items()])
            in0, out0 = self.gasto[nivel]["in"], self.gasto[nivel]["out"]
            (self.pasta / f"lote_{nivel}.json").write_text(json.dumps({"id": lote.id, "casos": len(novos), "estimado_usd": round(est, 4)}))
            while True:
                lote = self.cli.messages.batches.retrieve(lote.id)
                if lote.processing_status == "ended":
                    break
                time.sleep(self.espera)
            with self.arq_cache.open("a", encoding="utf-8") as f:
                for r in self.cli.messages.batches.results(lote.id):
                    reg = {"id": r.custom_id, "modelo": modelo, "ok": False}
                    if r.result.type == "succeeded":
                        msg = r.result.message
                        u = msg.usage
                        self.gasto[nivel]["in"] += u.input_tokens
                        self.gasto[nivel]["out"] += u.output_tokens
                        texto = next((b.text for b in msg.content if b.type == "text"), "")
                        if msg.stop_reason not in ("refusal", "max_tokens") and texto:
                            try:
                                reg.update(json.loads(texto), ok=True)
                            except json.JSONDecodeError:
                                pass
                    if not reg["ok"]:
                        self.gasto[nivel]["erros"] += 1
                    self.cache[reg["id"]] = reg
                    f.write(json.dumps(reg, ensure_ascii=False) + "\n")
            self.gasto[nivel]["usd"] += custo_real(modelo, self.gasto[nivel]["in"] - in0, self.gasto[nivel]["out"] - out0)
        self.gasto[nivel]["casos"] = len(ids)
        return {p: self.cache[i] for i, p in ids.items() if self.cache.get(i, {}).get("ok")}
