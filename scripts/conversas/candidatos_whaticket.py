"""Consolidação do modo --ia-alvo whaticket-sem-empresa: candidatos.csv, amostra_revisao.csv e RELATORIO.md.

candidatos.csv: uma linha por contato x campo que está VAZIO no Singu (empresa sem company_id, nome inválido,
cargo vazio) e ganhou proposta. situacao: preenche_vazio (empresa casada / nome / cargo), pessoa_fisica,
fora_do_singu (empresa citada que não existe em public.companies), ambigua (casa com várias). aplicavel_media=sim
quando confiança alta ou média, preenche_vazio, sem conflito e contato único para o número — é o que o
--aplicar-media grava. Só contagens no relatório; prova (≤ 80 caracteres) só no CSV local.
"""
from __future__ import annotations

import csv
import random
from collections import Counter
from pathlib import Path

from conversas_consolida import ALTA, BAIXA, MEDIA

COLS = ["contact_id", "chave", "campo", "valor_proposto", "company_id", "empresa_singu", "confianca", "conflito",
        "fontes", "n", "prova", "situacao", "contato_unico", "aplicavel_media"]
SEMENTE = 20261209


def _conf_ia(niveis: dict) -> str:
    return MEDIA if "sonnet" in niveis else BAIXA


def montar_candidatos(alvos: list[dict], resultados: dict, extra: dict, singu: dict, ind) -> tuple[list[dict], dict]:
    linhas, cont = [], Counter()
    for al in alvos:
        p = ("tel", al["chave"])
        r = resultados.get(p) or {}
        donos = singu["contato_por_tel"].get(al["chave"], set()) | {al["contact_id"]}
        unico = len(donos) == 1
        base = {"contact_id": al["contact_id"], "chave": al["chave"], "contato_unico": "sim" if unico else "nao"}
        campos = ([] if al["company_id"] else ["empresa"]) + ([] if al["nome_valido"] else ["nome"]) + ([] if al["cargo"] else ["cargo"])
        for campo in campos:
            pr = r.get(campo)
            if pr:
                ln = {**base, "campo": campo, "valor_proposto": pr["exibir"], "confianca": pr["conf"],
                      "conflito": "sim" if pr.get("conflito") else "", "fontes": pr["tipos"], "n": pr["n"],
                      "prova": pr["prova"], "situacao": "preenche_vazio"}
                if campo == "empresa":
                    ln["company_id"] = pr["valor"]
                    ln["empresa_singu"] = (ind.emp.get(pr["valor"]) or {}).get("nome_crm") or ""
                ln["aplicavel_media"] = "sim" if (pr["conf"] in (ALTA, MEDIA) and unico and not pr.get("conflito")) else "nao"
            elif campo == "empresa" and (fora := extra["fora"].get(p)):
                emp, prova, sit = fora.get("sonnet") or fora["haiku"]
                ln = {**base, "campo": campo, "valor_proposto": emp, "confianca": _conf_ia(fora), "fontes": "+".join(f"ia_{k}" for k in sorted(fora)),
                      "n": len(fora), "prova": prova, "situacao": sit, "aplicavel_media": "nao"}
            elif campo == "empresa" and (pf := extra["pf"].get(p)):
                ln = {**base, "campo": campo, "valor_proposto": "(pessoa física)", "confianca": _conf_ia(pf),
                      "fontes": "+".join(f"ia_{k}" for k in sorted(pf)), "n": len(pf), "prova": pf.get("sonnet") or pf["haiku"],
                      "situacao": "pessoa_fisica", "aplicavel_media": "nao"}
            else:
                cont[f"{campo}|sem_resposta"] += 1
                continue
            cont[f"{campo}|{ln['situacao']}|{ln['confianca']}"] += 1
            cont[f"{campo}|aplicavel_media"] += ln["aplicavel_media"] == "sim"
            linhas.append({c: ln.get(c, "") for c in COLS})
        for campo in campos:
            cont[f"{campo}|alvo"] += 1
    return linhas, dict(cont)


def escrever_csv(arq: Path, linhas: list[dict], cols: list[str] = COLS) -> None:
    with arq.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        w.writerows(linhas)


def amostra(linhas: list[dict], alvos: list[dict], arquivo, n_empresa: int = 40, n_outros: int = 20) -> list[dict]:
    """Sorteio fixo (SEMENTE) de linhas de confiança MÉDIA aplicáveis: 40 de empresa casada, 20 de nome/cargo."""
    rnd = random.Random(SEMENTE)
    emp = [ln for ln in linhas if ln["campo"] == "empresa" and ln["confianca"] == MEDIA and ln["aplicavel_media"] == "sim"]
    out = [ln for ln in linhas if ln["campo"] in ("nome", "cargo") and ln["confianca"] == MEDIA and ln["aplicavel_media"] == "sim"]
    sel = rnd.sample(emp, min(n_empresa, len(emp))) + rnd.sample(out, min(n_outros, len(out)))
    por_id = {al["contact_id"]: al for al in alvos}
    res = []
    for ln in sel:
        al = por_id[ln["contact_id"]]
        nome_wt, _ = arquivo.perfil(al["ids"])
        mds = [(arquivo.indice.get(i) or {}).get("md") for i in al["ids"]]
        res.append({**ln, "nome_atual_singu": al["nome"], "nome_salvo_whaticket": nome_wt,
                    "timeline": " ".join(str(arquivo.pasta / "timeline" / m) for m in mds if m), "conferido": ""})
    return res


def escrever_relatorio(arq: Path, cont: dict, info: dict, n_alvos: int) -> None:
    def c(k):
        return cont.get(k, 0)

    md = ["# IA nos contatos do WhaTicket sem empresa — relatório (só contagens)", "",
          f"- Contatos-alvo (ligados ao WhaTicket, sem empresa ou com nome inválido): {n_alvos}",
          f"- Números (chaves) dos alvos: {info.get('chaves', 0)}; com mensagem do cliente (foram à IA): {info.get('casos_ia', 0)}; "
          f"sem mensagem do cliente: {info.get('chaves_sem_mensagem_do_cliente', 0)}",
          f"- Estimativa Haiku antes do envio: US$ {info.get('estimativa_haiku_usd', 0)}",
          f"- Sonnet: difíceis {info.get('casos_sonnet_dificeis', 0)}, enviados {info.get('casos_sonnet_enviados', 0)}",
          f"- CNPJ escrito pelo cliente e casado no Singu: {info.get('cnpj_no_trecho_casado', 0)}", ""]
    if info.get("abortado"):
        md += [f"**Abortado pelo teto:** {info['abortado']}", ""]
    if g := info.get("gasto"):
        md += [f"**Custo real total: US$ {info.get('gasto_total_usd')}** (Batch API, metade do preço)", "",
               "| nível | casos | do cache | sem resposta válida | canceladas (reenviadas) | tokens entrada | tokens saída | US$ |",
               "|---|---:|---:|---:|---:|---:|---:|---:|"]
        md += [f"| {k} | {v['casos']} | {v['do_cache']} | {v['erros']} | {v.get('nao_vieram', 0)} | {v['in']} | {v['out']} | {v['usd']:.4f} |"
               for k, v in g.items()]
        md.append("")
    md += ["## Resultado por campo (só campos vazios no Singu)", "",
           "| campo | alvos | alta | média | baixa | pessoa física | fora do Singu | ambígua | sem resposta | aplicável (alta+média) |",
           "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for campo in ("empresa", "nome", "cargo"):
        pv = [c(f"{campo}|preenche_vazio|{x}") for x in (ALTA, MEDIA, BAIXA)]
        pf = sum(c(f"{campo}|pessoa_fisica|{x}") for x in (MEDIA, BAIXA))
        fo = sum(c(f"{campo}|fora_do_singu|{x}") for x in (MEDIA, BAIXA))
        am = sum(c(f"{campo}|ambigua|{x}") for x in (MEDIA, BAIXA))
        md.append(f"| {campo} | {c(f'{campo}|alvo')} | {pv[0]} | {pv[1]} | {pv[2]} | {pf} | {fo} | {am} | "
                  f"{c(f'{campo}|sem_resposta')} | {c(f'{campo}|aplicavel_media')} |")
    md += ["", "Pessoa física / fora do Singu / ambígua: média = Sonnet respondeu; baixa = só Haiku. Nunca são gravados.", ""]
    arq.write_text("\n".join(md) + "\n", encoding="utf-8")


def ler_candidatos(arq: Path) -> list[dict]:
    with arq.open(encoding="utf-8") as f:
        return list(csv.DictReader(f))
