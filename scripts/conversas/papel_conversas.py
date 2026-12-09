"""Conversa -> evidências para a etapa de criar empresas: CNPJ citado e papel da empresa (IA, opcional).

CNPJ citado: (a) CNPJ válido escrito pelo cliente (linhas 'C:') no trecho que foi à IA na rodada do candidatos.csv;
(b) o campo `cnpj` que a IA devolveu nessa rodada (cache em --pasta-ia-origem, achado pela mesma chave do caso:
o trecho é remontado igual, ia_whaticket.montar_trecho com 4000 caracteres). Nada é chamado de novo.

Papel (só com --ia-executar): Haiku 5.5 via Message Batches (ia_conversas.EtapaIA, teto duro), um caso por empresa
a criar ou ligar, com o trecho mínimo de até 2 contatos (2.000 caracteres cada). A resposta é uma fonte entre três
(empresas_novas.combinar_papel). Conteúdo das mensagens só em memória e no lote enviado; em disco só a resposta.
"""
from __future__ import annotations

import json
from pathlib import Path

import conversas_texto as T
from ia_whaticket import cnpjs_cliente, montar_trecho

INSTRUCAO_PAPEL = (
    "Abaixo está o começo e o fim do histórico de WhatsApp entre a Promo Brindes (empresa de brindes corporativos) e "
    "contatos de uma empresa. Linhas 'C:' foram escritas pelo contato; 'A:' pelo atendente da Promo Brindes; '[...]' "
    "marca mensagens omitidas. O cabeçalho diz o nome da empresa como foi citado. Diga, só com base no texto, qual é a "
    "relação dessa empresa com a Promo Brindes (pode haver mais de uma): "
    "cliente = compra ou pede orçamento de brindes à Promo; "
    "fornecedor = a Promo compra dela, pede cotação ou preço a ela, recebe produto ou nota fiscal dela, ou ela faz "
    "gravação, personalização, costura ou outro serviço de produção para a Promo; "
    "transportadora = coleta, entrega, cota ou cobra frete, rastreia carga ou encomenda para a Promo; "
    "concorrente = outra empresa de brindes disputando o mesmo cliente; "
    "parceiro = indica clientes ou faz negócio conjunto. Se o texto não deixar claro, use 'indefinido'. "
    "Para fornecedor, diga a categoria (revenda = produto pronto que a Promo revende; suprimentos = insumos e "
    "embalagens; gravação; facção/corte/costura; outro) e o tipo de atuação (importadora, fabricante, distribuidor, "
    "prestador de serviço, outro); para os demais papéis deixe esses dois vazios. 'prova' é a frase curta do texto "
    "que sustenta o papel (até 80 caracteres). confianca: alta (dito com todas as letras), media (claro pelo "
    "contexto), baixa (indício fraco).")
_PAPEIS = ["cliente", "fornecedor", "transportadora", "concorrente", "parceiro", "indefinido"]
ESQUEMA_PAPEL = {"type": "object", "additionalProperties": False,
                 "required": ["papeis", "categoria_fornecedor", "tipo_atuacao", "prova", "confianca"],
                 "properties": {"papeis": {"type": "array", "items": {"type": "string", "enum": _PAPEIS}},
                                "categoria_fornecedor": {"type": "string", "enum": ["", "revenda", "suprimentos", "gravação",
                                                                                    "facção/corte/costura", "outro"]},
                                "tipo_atuacao": {"type": "string", "enum": ["", "importadora", "fabricante", "distribuidor",
                                                                            "prestador de serviço", "outro"]},
                                "prova": {"type": "string"},
                                "confianca": {"type": "string", "enum": ["alta", "media", "baixa"]}}}
SAIDA_PAPEL = {"claude-haiku-5-5": 250, "claude-sonnet-5-5": 300}
CATEGORIA_SINGU = {"revenda": "Revenda", "suprimentos": "Suprimentos", "gravação": "Gravação",
                   "facção/corte/costura": "Facção/Corte/Costura"}


def ids_por_contato(conn, contact_ids: list[str]) -> dict[str, list[str]]:
    """ids do WhaTicket gravados no rastro extra_data.importacao_whaticket de cada contato (só leitura)."""
    out = {}
    for cid, r in conn.execute("select id::text, extra_data->'importacao_whaticket' from public.contacts where id = any(%s::uuid[])",
                               (contact_ids,)):
        out[cid] = [str(i) for i in (r or {}).get("ids") or []]
    return out


def cnpjs_citados(linhas: list[dict], ids: dict[str, list[str]], arquivo, pasta_ia_origem: Path | None, max_chars: int = 4000) -> dict[str, list[str]]:
    """contact_id -> CNPJs válidos (escritos pelo cliente no trecho ou devolvidos pela IA na rodada anterior)."""
    from ia_conversas import MODELOS, chave_caso

    cache = {}
    arq = pasta_ia_origem / "respostas.jsonl" if pasta_ia_origem else None
    if arq and arq.exists():
        for linha in arq.read_text(encoding="utf-8").splitlines():
            r = json.loads(linha)
            if r.get("ok") and T.cnpj_valido(r.get("cnpj") or ""):
                cache[r["id"]] = T.achar_cnpjs(r["cnpj"])[0] if T.achar_cnpjs(r["cnpj"]) else None
    out = {}
    for ln in linhas:
        cid = ln["contact_id"]
        msgs = arquivo.mensagens(ids.get(cid) or [])
        nome, email = arquivo.perfil(ids.get(cid) or [])
        trecho, _ = montar_trecho(msgs, nome, email, max_chars)
        achados = cnpjs_cliente(trecho)
        for m in ("haiku", "sonnet"):
            if c := cache.get(chave_caso(("tel", ln["chave"]), trecho, MODELOS[m])):
                achados.append(c)
        if achados:
            out[cid] = list(dict.fromkeys(achados))
    return out


def caso_papel(grupo, ids: dict[str, list[str]], arquivo, max_chars: int = 2000, max_contatos: int = 2) -> str | None:
    """Trecho mínimo para a IA de papel: até 2 contatos do grupo (os com mais mensagens), 2.000 caracteres cada."""
    partes = []
    contatos = sorted(grupo.contatos, key=lambda c: -len(ids.get(c.contact_id) or []))[:max_contatos]
    for c in contatos:
        msgs = arquivo.mensagens(ids.get(c.contact_id) or [])
        trecho, st = montar_trecho(msgs, "", "", max_chars, n_ini=25, n_fim=15)
        if st["n_msgs"]:
            partes.append("\n".join(trecho.splitlines()[2:]))  # sem o cabeçalho de nome salvo/e-mail
    if not partes:
        return None
    return f"Empresa citada: {grupo.nome}\n" + "\n=== outro contato da mesma empresa ===\n".join(partes)
