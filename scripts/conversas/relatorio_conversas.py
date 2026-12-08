"""RELATORIO.md do extrator: só contagens (nenhum nome, e-mail, telefone ou texto de mensagem)."""
from __future__ import annotations

import datetime as dt
from collections import Counter
from pathlib import Path

CONFS = ("alta", "média", "baixa")
# Etapa IA opcional (NÃO executada): preço por milhão de tokens (tabela da API em 2026-11-03).
PRECOS = {"claude-haiku-5-5": (0.10, 0.50), "claude-sonnet-5-5": (2.00, 10.00)}
TOKENS_PROMPT, TOKENS_SAIDA, CHARS_POR_TOKEN = 450, 80, 3.6


def _tabela(cab: list[str], linhas: list[list]) -> list[str]:
    out = ["| " + " | ".join(cab) + " |", "|" + "|".join("---" if i == 0 else "---:" for i in range(len(cab))) + "|"]
    return out + ["| " + " | ".join(str(x) for x in ln) + " |" for ln in linhas]


def escrever_relatorio(arq: Path, linhas, ex, fontes, wt, plano, gravados, ia: bool, ind, ia_info: dict | None = None) -> None:
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    r = ["# Extrator de conversas: nome, empresa e cargo por pessoa", "",
         f"- Modo: **{'APLICADO' if gravados is not None else 'SIMULAÇÃO (nada gravado)'}** — {agora}",
         f"- Pessoas analisadas (chave e-mail ou telefone): **{len(linhas)}** "
         f"(e-mail {sum(ln['chave_tipo'] == 'email' for ln in linhas)}, telefone {sum(ln['chave_tipo'] == 'tel' for ln in linhas)}, "
         f"outro {sum(ln['chave_tipo'] not in ('email', 'tel') for ln in linhas)})",
         f"- Empresas do Singu no índice: {len(ind.emp)}", ""]
    r += ["## Fontes", ""]
    por_fonte = Counter()
    for ln in linhas:
        for f in ln["fontes"].split("+"):
            if f:
                por_fonte[f] += 1
    linhas_f = [[f.nome, f.situacao, ""] for f in fontes]
    for k in sorted(por_fonte):
        linhas_f.append([f"pessoas com {k}", "", por_fonte[k]])
    for k in sorted(c for c in ex.cont if c.startswith("msgs_")):
        linhas_f.append([f"registros lidos {k[5:]} (e-mail/ligação/sessão/contato/atendimento)", "", ex.cont[k]])
    r += _tabela(["fonte", "situação", "quantidade"], linhas_f) + [""]
    chats = getattr(fontes[0], "chats", {})
    if chats:
        neg = sum("ACCESS_DENIED" in (c.get("erro") or "") for c in chats.values())
        com = sum(any(m["autor"] == "cliente" for m in c["msgs"]) for c in chats.values())
        r += [f"Chats do Bitrix (texto baixado com imopenlines.session.history.get): {len(chats)} sessões no cache; "
              f"com mensagem do cliente {com}; Bitrix negou acesso (ACCESS_DENIED) {neg}; outros erros "
              f"{sum(bool(c.get('erro')) for c in chats.values()) - neg}; com mais páginas não lidas "
              f"{sum(bool(c.get('mais_paginas')) for c in chats.values())}.", ""]
    wtf = next((f for f in fontes if f.nome == "whaticket"), None)
    if wtf and getattr(wtf, "atendimentos", 0):
        r += [f"WhaTicket (API, cache local): {wtf.atendimentos} atendimentos lidos; com mensagem do cliente {wtf.com_texto}; "
              f"erros {wtf.erros}; com miolo não lido (modo início+fim ou teto de páginas) {wtf.truncados}; mídias só contadas {wtf.midia}.", ""]
    zf = next((f for f in fontes if f.nome == "zapp"), None)
    if zf and getattr(zf, "contatos", 0):
        r += [f"Zapp (banco, só leitura, cache local): {zf.contatos} contatos com mensagem; {zf.msgs} mensagens (cliente + atendente).", ""]
    r += ["## Leitura dos e-mails", ""]
    r += _tabela(["item", "quantidade"], [[k, ex.cont[k]] for k in (
        "email_cliente", "email_com_remetente", "email_massa_ou_sistema", "tel_assinatura",
        "cnpj_fora_do_singu", "cnpj_nossos_descartados")]) + [""]
    r += ["## Resultado por campo e confiança", ""]
    linhas_c = []
    for campo in ("empresa", "nome", "cargo"):
        c = Counter(ln[f"{campo}_conf"] or "nenhuma" for ln in linhas)
        linhas_c.append([campo, *[c[x] for x in CONFS], c["nenhuma"]])
    r += _tabela(["campo", "alta", "média", "baixa", "sem proposta"], linhas_c) + [""]
    r += ["### Por fonte que sustenta o valor escolhido (uma pessoa conta em cada fonte que votou nele)", ""]
    linhas_ff = []
    for campo in ("empresa", "nome", "cargo"):
        c = Counter((f, ln[f"{campo}_conf"]) for ln in linhas if ln[f"{campo}_conf"] for f in ln[f"{campo}_fontes"].split("+"))
        for f in sorted({f for f, _ in c}):
            linhas_ff.append([campo, f, *[c[(f, x)] for x in CONFS]])
    r += _tabela(["campo", "fonte", "alta", "média", "baixa"], linhas_ff) + [""]
    for campo in ("empresa", "nome", "cargo"):
        c = Counter((ln[f"{campo}_tipo"], ln[f"{campo}_conf"]) for ln in linhas if ln[f"{campo}_conf"])
        r += [f"### {campo}: evidência × confiança (top 15)", ""]
        r += _tabela(["evidências", "confiança", "pessoas"], [[t or "-", cf, n] for (t, cf), n in c.most_common(15)]) + [""]
    r += ["## Comparação com o Singu", ""]
    cont_ct = Counter("único" if ln["contato_singu"] not in ("", "varios") else (ln["contato_singu"] or "nenhum") for ln in linhas)
    r += [f"- Pessoas com contato no Singu: único {cont_ct['único']}, vários {cont_ct['varios']}, nenhum {cont_ct['nenhum']}", ""]
    linhas_s = []
    for campo in ("empresa", "nome", "cargo"):
        for st in ("confirma", "diverge", "preenche_vazio", "sem_contato"):
            c = Counter(ln[f"{campo}_conf"] for ln in linhas if ln[f"{campo}_status"] == st)
            linhas_s.append([campo, st, *[c[x] for x in CONFS]])
    r += _tabela(["campo", "status", "alta", "média", "baixa"], linhas_s) + [""]
    nada = sum(not (ln["empresa_conf"] or ln["nome_conf"] or ln["cargo_conf"]) for ln in linhas)
    r += [f"- Pessoas sem nenhuma proposta (nem nome, nem empresa, nem cargo): **{nada}**",
          f"- Pessoas com empresa alta ou média: **{sum(ln['empresa_conf'] in ('alta', 'média') for ln in linhas)}**", ""]
    r += ["## Cruzamento com o WhaTicket", ""]
    if wt.get("situacao") != "ok":
        r += [f"- {wt.get('situacao')}", ""]
    else:
        r += [f"- Números únicos do WhaTicket: **{wt['numeros']}**; com conversa ou assinatura nas fontes: "
              f"**{wt.get('com_conversa_ou_assinatura', 0)}**; linhas no arquivo de descobertas: {wt['linhas_arquivo']}", ""]
        r += _tabela(["item", "números"], [[k, v] for k, v in sorted(wt.items()) if k not in ("situacao", "numeros", "linhas_arquivo")]) + [""]
    r += ["## --aplicar (só alta, só vazio, só contato único)", ""]
    campos = Counter(c for ln in plano for c in ln["aplicavel"])
    r += [f"- Contatos que receberiam gravação: **{len(plano)}** — nome {campos['nome']}, cargo {campos['cargo']}, "
          f"empresa {campos['empresa']} (empresa dispara detect_contact_intel_changes -> people_intelligence_events)"]
    if gravados is not None:
        r += [f"- Gravado: {gravados}"]
    if ia_info:
        r += ["", "## Etapa IA executada (Message Batches; só evidência: Haiku sozinho = baixa, Sonnet até média)", ""]
        if ia_info.get("abortado"):
            r += [f"- **Abortada pelo teto:** {ia_info['abortado']}"]
        r += [f"- Casos Haiku (sem empresa alta/média, com texto da pessoa): {ia_info.get('casos_haiku', 0)}; "
              f"difíceis para o Sonnet: {ia_info.get('casos_sonnet_dificeis', 0)}, enviados: {ia_info.get('casos_sonnet_enviados', 0)}",
              f"- Evidências geradas — Haiku: {ia_info.get('evidencias_haiku', {})}; Sonnet: {ia_info.get('evidencias_sonnet', {})}",
              f"- **Custo real total: US$ {ia_info.get('gasto_total_usd', 0):.4f}** (Batch API, metade do preço)", ""]
        r += _tabela(["nível", "casos", "do cache", "erros", "tokens entrada", "tokens saída", "US$"],
                     [[n, g["casos"], g["do_cache"], g["erros"], g["in"], g["out"], f"{g['usd']:.4f}"] for n, g in ia_info.get("gasto", {}).items()]) + [""]
        if ia_info.get("depois"):
            linhas_d = []
            for campo in ("empresa", "nome", "cargo"):
                for cf in ("alta", "média", "baixa", "nenhuma"):
                    a0, d0 = ia_info["antes"][campo].get(cf, 0), ia_info["depois"][campo].get(cf, 0)
                    linhas_d.append([campo, cf, a0, d0, f"{d0 - a0:+d}"])
            r += ["### Contagens antes × depois da IA", ""] + _tabela(["campo", "confiança", "antes", "depois", "diferença"], linhas_d) + [""]
    r += ["", "## Etapa IA opcional (--ia): estimativa, NÃO executada", ""]
    casos = [ln for ln in linhas if ln["texto_cliente"] and ln["empresa_conf"] not in ("alta", "média")]
    chars = sum(min(ln["texto_cliente"], 1200) for ln in casos)
    t_in = len(casos) * TOKENS_PROMPT + chars / CHARS_POR_TOKEN
    t_out = len(casos) * TOKENS_SAIDA
    r += [f"- Casos (pessoa com texto escrito por ela e sem empresa alta/média): **{len(casos)}**",
          f"- Tokens estimados: entrada {t_in / 1e6:.2f} mi (prompt fixo {TOKENS_PROMPT} + trecho de até 1.200 caracteres), "
          f"saída {t_out / 1e6:.2f} mi ({TOKENS_SAIDA}/caso)"]
    for modelo, (pin, pout) in PRECOS.items():
        custo = t_in / 1e6 * pin + t_out / 1e6 * pout
        r += [f"- {modelo}: ~US$ {custo:.2f} (Batch API, -50%: ~US$ {custo / 2:.2f})"]
    r += ["- Prompt previsto: \"Trecho de conversa de um cliente B2B. Responda só JSON {nome, empresa, cargo, prova}; "
          "campo nulo se o trecho não disser. Não invente.\" A empresa devolvida passa pelo mesmo casamento único com o Singu; "
          "resultado entra como evidência 'ia' de peso fraco (nunca alta sozinha).", ""]
    if not ia:
        r += ["(rodado sem --ia: estimativa mostrada só como referência)", ""]
    arq.write_text("\n".join(r) + "\n", encoding="utf-8")
