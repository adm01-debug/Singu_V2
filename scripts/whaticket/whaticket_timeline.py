"""Timeline por contato para leitura por agentes de IA (funções puras + escrita dos arquivos).

Por contato: timeline/<telefone>-<nome>.md (cronológica, fuso America/Sao_Paulo) e .jsonl (uma linha por
mensagem, campos normalizados); grupos em timeline/grupos/. Índice: INDICE.md e indice.csv.
"""
from __future__ import annotations

import csv
import datetime as dt
import json
import re
import unicodedata
from pathlib import Path
from zoneinfo import ZoneInfo

FUSO = ZoneInfo("America/Sao_Paulo")
TIPOS_TEXTO = {None, "", "chat", "text", "conversation", "extendedText", "extendedTextMessage"}


def sanitizar(nome: str | None, maximo: int = 40) -> str:
    t = unicodedata.normalize("NFD", nome or "").encode("ascii", "ignore").decode()
    t = re.sub(r"[^A-Za-z0-9]+", "-", t).strip("-").lower()
    return (t[:maximo].rstrip("-")) or "sem-nome"


def digitos(numero: str | None) -> str:
    return re.sub(r"\D", "", numero or "")


def pasta_contato(contato: dict | None, eh_grupo: bool = False) -> str:
    """Pasta estável do contato (mídia e timeline): telefone; sem telefone, o id."""
    c = contato or {}
    base = digitos(c.get("number")) or f"id-{c.get('id') or 'desconhecido'}"
    return f"grupo-{base}" if eh_grupo else base


def hora_local(iso: str | None) -> str:
    if not iso:
        return "????-??-?? ??:??"
    d = dt.datetime.fromisoformat(iso.replace("Z", "+00:00"))
    if d.tzinfo is None:
        d = d.replace(tzinfo=dt.timezone.utc)
    return d.astimezone(FUSO).strftime("%Y-%m-%d %H:%M")


def relativo_midia(caminho: str | None) -> str | None:
    """Caminho do anexo a partir da pasta midia/ (os arquivos podem mudar de disco): <telefone>/<id>.<ext>."""
    if not caminho:
        return None
    return caminho.rsplit("/midia/", 1)[-1].removeprefix("midia/")


def normalizar(m: dict, ticket_id: str, usuarios: dict, anexos: dict, nomes: dict | None = None) -> dict:
    """Mensagem crua da API -> linha da timeline. `nomes` = {id do atendente: nome} de usuarios.json."""
    midia = m.get("mediaType") not in TIPOS_TEXTO
    anexo = anexos.get(m["id"]) if midia else None
    return {"id": m["id"], "atendimento": ticket_id, "data_utc": m.get("createdAt"), "data_local": hora_local(m.get("createdAt")),
            "autor": "atendente" if m.get("fromMe") else "cliente",
            "atendente": (usuarios.get(m.get("userId")) or (f"usuário {m['userId'][:8]}" if m.get("userId") else None))
            if m.get("fromMe") else None,
            "nota_interna": bool(m.get("isNote")), "apagada": bool(m.get("isDeleted")),
            "texto": m.get("body") or "", "tipo": m.get("mediaType") or "texto",
            "anexo": (anexo or {}).get("relativo") if midia else None,
            "anexo_erro": (anexo or {}).get("erro") if midia else None, "ack": m.get("ack"),
            "atendente_id": m.get("userId") if m.get("fromMe") else None,
            "atendente_nome": ((nomes or {}).get(m.get("userId")) or usuarios.get(m.get("userId"))) if m.get("fromMe") else None,
            "anexo_relativo": relativo_midia((anexo or {}).get("relativo")) if midia else None}


def nome_atendente(n: dict) -> str | None:
    """Nome com o código ("Joana (1a2b3c4d)") quando o nome veio de usuarios.json; senão, o que já havia."""
    if n.get("atendente_nome") and n["atendente_nome"] != n["atendente"]:
        return f"{n['atendente_nome']} ({(n.get('atendente_id') or '')[:8]})"
    return n["atendente"]


def linha_md(n: dict) -> str:
    quem = "Cliente" if n["autor"] == "cliente" else f"Atendente {nome_atendente(n) or '(sem usuário)'}"
    marcas = "".join(x for x, ok in (("[nota interna] ", n["nota_interna"]), ("[apagada] ", n["apagada"])) if ok)
    texto = re.sub(r"\s*\n\s*", " ⏎ ", n["texto"].strip())
    partes = [f"{n['data_local']} — {quem} — {marcas}{texto}".rstrip(" —")]
    if n["tipo"] not in TIPOS_TEXTO and n["tipo"] != "texto":
        partes.append(f"[anexo: {n['tipo']}, {n['anexo']}]" if n["anexo"] else f"[anexo: {n['tipo']}, não baixado: {n['anexo_erro'] or 'pendente'}]")
    return " ".join(partes)


def cabecalho(contato: dict, linhas: list[dict], grupo: bool) -> list[str]:
    tags = ", ".join(sorted({(t.get("name") or "").strip() for t in contato.get("tags") or [] if isinstance(t, dict)} - {""}))
    atend = ", ".join(sorted({nome_atendente(n) for n in linhas if n["atendente"]}))
    return [f"# {'Grupo' if grupo else 'Contato'}: {contato.get('name') or '(sem nome)'}", "",
            f"- Número: {contato.get('number') or '-'}", f"- E-mail: {contato.get('email') or '-'}", f"- Tags: {tags or '-'}",
            f"- Primeira mensagem: {linhas[0]['data_local'] if linhas else '-'}",
            f"- Última mensagem: {linhas[-1]['data_local'] if linhas else '-'}",
            f"- Total de mensagens: {len(linhas)} (cliente {sum(n['autor'] == 'cliente' for n in linhas)}, "
            f"atendente {sum(n['autor'] == 'atendente' for n in linhas)}, notas internas {sum(n['nota_interna'] for n in linhas)})",
            f"- Atendimentos: {len({n['atendimento'] for n in linhas})}", f"- Atendentes: {atend or '-'}",
            "- Horários em America/Sao_Paulo. Formato: data hora — autor — texto; anexos entre colchetes.", ""]


def escrever_contato(destino: Path, contato: dict, msgs_por_ticket: dict[str, list[dict]], usuarios: dict,
                     anexos: dict, grupo: bool = False, nomes: dict | None = None) -> dict:
    """Gera .md e .jsonl do contato a partir das mensagens cruas (deduplicadas por id). Devolve a linha do índice."""
    vistos, linhas = set(), []
    for tid, msgs in msgs_por_ticket.items():
        for m in msgs:
            if m["id"] in vistos:
                continue
            vistos.add(m["id"])
            linhas.append(normalizar(m, tid, usuarios, anexos, nomes))
    linhas.sort(key=lambda n: (n["data_utc"] or "", n["id"]))
    nome = f"{pasta_contato(contato, grupo)}-{sanitizar(contato.get('name'))}"
    pasta = destino / ("grupos" if grupo else "")
    pasta.mkdir(parents=True, exist_ok=True)
    (pasta / f"{nome}.md").write_text("\n".join(cabecalho(contato, linhas, grupo) + [linha_md(n) for n in linhas]) + "\n", encoding="utf-8")
    with (pasta / f"{nome}.jsonl").open("w", encoding="utf-8") as f:
        for n in linhas:
            f.write(json.dumps(n, ensure_ascii=False) + "\n")
    rel = f"{'grupos/' if grupo else ''}{nome}"
    return {"contato_id": contato.get("id"), "numero": contato.get("number") or "", "nome": contato.get("name") or "",
            "grupo": grupo, "md": f"{rel}.md", "jsonl": f"{rel}.jsonl", "atendimentos": len(msgs_por_ticket),
            "mensagens": len(linhas), "anexos": sum(1 for n in linhas if n["anexo"]),
            "primeira": linhas[0]["data_local"] if linhas else "", "ultima": linhas[-1]["data_local"] if linhas else ""}


def escrever_indice(destino: Path, linhas: list[dict]) -> None:
    linhas = sorted(linhas, key=lambda x: (x["grupo"], x["ultima"] or ""), reverse=False)
    cols = ["contato_id", "numero", "nome", "grupo", "md", "jsonl", "atendimentos", "mensagens", "anexos", "primeira", "ultima"]
    with (destino / "indice.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        w.writerows(linhas)
    com = [x for x in linhas if x["mensagens"]]
    md = ["# Índice das conversas do WhaTicket", "",
          f"- Contatos: {len(linhas)} (com conversa {len(com)}; grupos {sum(x['grupo'] for x in linhas)})",
          f"- Mensagens: {sum(x['mensagens'] for x in linhas)}; anexos baixados: {sum(x['anexos'] for x in linhas)}",
          f"- Período: {min((x['primeira'] for x in com), default='-')} a {max((x['ultima'] for x in com), default='-')}",
          "- Cada contato tem um .md (leitura) e um .jsonl (uma mensagem por linha). Horários em America/Sao_Paulo.", "",
          "| contato | número | mensagens | período | arquivo |", "|---|---|---:|---|---|"]
    for x in sorted(com, key=lambda x: x["ultima"], reverse=True):
        nome = (x["nome"] or "(sem nome)").replace("|", "/")
        md.append(f"| {nome} | {x['numero']} | {x['mensagens']} | {x['primeira'][:10]} a {x['ultima'][:10]} | [{x['md']}]({x['md']}) |")
    (destino / "INDICE.md").write_text("\n".join(md) + "\n", encoding="utf-8")


def _indice(pasta: Path) -> dict:
    arq = pasta / "indice.csv"
    if not arq.exists():
        return {}
    with arq.open(encoding="utf-8", newline="") as f:
        return {(x["contato_id"] or x["jsonl"], x["grupo"]): x for x in csv.DictReader(f)}


def conferir(nova: Path, atual: Path) -> dict:
    """Lê todos os .jsonl da pasta nova e compara com o índice da atual. `ok` só se nenhuma conversa perdeu mensagem,
    nada está fora de ordem nem repetido e o índice bate com os arquivos."""
    r = {"contatos": 0, "com_conversa": 0, "mensagens": 0, "anexos_ligados": 0, "fora_de_ordem": 0, "repetidas": 0,
         "indice_diferente": 0, "conversas_que_perderam_mensagem": [], "conversas_novas_ou_maiores": 0,
         "atendentes_sem_nome": 0, "mensagens_de_atendente_sem_nome": 0, "ultima_mensagem_utc": ""}
    antes, sem_nome = _indice(atual), set()
    depois = _indice(nova)
    for chave, x in depois.items():
        r["contatos"] += 1
        if x["jsonl"]:
            ids, anterior, n = set(), ("", ""), 0
            with (nova / x["jsonl"]).open(encoding="utf-8") as f:
                for linha in f:
                    m = json.loads(linha)
                    n += 1
                    r["repetidas"] += m["id"] in ids
                    ids.add(m["id"])
                    ordem = (m["data_utc"] or "", m["id"])
                    r["fora_de_ordem"] += ordem < anterior
                    anterior = ordem
                    r["anexos_ligados"] += bool(m["anexo"])
                    r["ultima_mensagem_utc"] = max(r["ultima_mensagem_utc"], m["data_utc"] or "")
                    if m["atendente_id"] and not m["atendente_nome"]:
                        sem_nome.add(m["atendente_id"])
                        r["mensagens_de_atendente_sem_nome"] += 1
            r["mensagens"] += n
            r["com_conversa"] += n > 0
            r["indice_diferente"] += n != int(x["mensagens"])
        r["conversas_novas_ou_maiores"] += int(x["mensagens"]) > int(antes.get(chave, {}).get("mensagens") or 0)
    r["conversas_que_perderam_mensagem"] = [k[0] for k, x in antes.items()
                                             if int(x["mensagens"]) > int(depois.get(k, {}).get("mensagens") or 0)]
    r["atendentes_sem_nome"] = len(sem_nome)
    r["ok"] = not (r["fora_de_ordem"] or r["repetidas"] or r["indice_diferente"] or r["conversas_que_perderam_mensagem"])
    return r
