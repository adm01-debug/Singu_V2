#!/usr/bin/env python3
"""Importa para o Singu os contatos do WhaTicket (exportação de 08/02/2026).

Para cada número: descobre a EMPRESA do Singu, o NOME e o CARGO, cada um com fonte e confiança
(alta/média/baixa), e decide o grupo:
  contato_existente   número já é de um contato do Singu (ou do contato do Bitrix já no Singu):
                      só completa vazio (cargo, nome, telefone WhatsApp se faltar)
  empresa_telefone    número é telefone de empresa no Singu: cria contato nessa empresa
  empresa_descoberta  empresa achada no Bitrix, no nome do WhaTicket, no e-mail ou no backup
  revisao             empresa ou nome com confiança média/baixa: só contagem (--incluir-media grava a média)
  aguarda_bitrix      o número é de um contato do Bitrix que ainda não está no Singu: o importador de
                      cadastro do Bitrix cria; aqui não cria para não duplicar
  sem_empresa         não achou empresa: DECISÃO DO DONO (--criar-sem-empresa, desligado)
  grupos de WhatsApp e números inválidos ficam fora (só contagem).

Fontes, nesta ordem: Singu (contact_phones/contacts, company_phones) > Bitrix ao vivo (telefones de
contatos e empresas, cache em --cache) > backup do staging de 18/03/2026 > nome no WhaTicket >
domínio do e-mail. Foto de perfil e última mensagem só são contadas (URL do WhatsApp expira;
--ultima-interacao grava last_interaction_at só onde está vazio).

Sem --aplicar é só simulação. Relatório e CSV sem dado pessoal (só ids internos, grupo e ação).
Variáveis: SINGU_DB_URL; BITRIX_MCP_URL ou BITRIX_WEBHOOK_URL (opcional se o cache existir).
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fontes_whaticket import (carregar_backup_staging, carregar_bitrix, cargo_bitrix,  # noqa: E402
                              indexar_bitrix)
from gravar_whaticket import SQL_NUTRICAO_ATIVA, completar_contato, criar_contato, incluir_telefone  # noqa: E402
from whaticket_lib import (ALTA, BAIXA, MEDIA, ORDEM_CONF, casar_empresa, chave, confianca_nome,  # noqa: E402
                           consolidar, dominio_email, dominio_site, limpar_nome_pessoa, melhor,
                           nome_indexavel, nome_invalido, sem_acento, separar_nome)

DONO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes" (convenção das importações)
PADRAO = Path.home() / "projetos/_tmp/claude/whaticket"


def carregar_singu(conn) -> dict:
    s: dict = {"contatos": {}, "por_chave": defaultdict(set), "emp_por_chave": defaultdict(set),
               "empresas": {}, "por_bitrix_emp": {}, "por_bitrix_ct": {}, "indice": defaultdict(set),
               "por_dominio": defaultdict(set), "enriq_0103": set(),
               "nome_na_empresa": defaultdict(set), "primeiro_na_empresa": defaultdict(set)}
    for r in conn.execute("""select id::text, company_id::text, first_name, last_name, cargo, avatar_url,
            last_interaction_at, bitrix_contact_id, deleted_at is not null, is_duplicate, duplicate_of::text,
            whatsapp, phone from public.contacts"""):
        cid = r[0]
        s["contatos"][cid] = {"company_id": r[1], "nome": bool((r[2] or "").strip() or (r[3] or "").strip()),
                              "cargo": bool((r[4] or "").strip()), "foto": bool(r[5]), "ultima": r[6],
                              "excluido": r[8], "dup_de": r[10] if r[9] else None}
        nome = sem_acento(limpar_nome_pessoa(f"{r[2] or ''} {r[3] or ''}"))
        if r[1] and nome and not r[8] and not r[9]:
            s["nome_na_empresa"][(r[1], nome)].add(cid)
            s["primeiro_na_empresa"][(r[1], nome.split()[0])].add(cid)
        if r[7]:
            s["por_bitrix_ct"][int(r[7])] = cid
        for tel in (r[11], r[12]):
            if k := chave(tel):
                s["por_chave"][k].add(cid)
    for cid, num, fonte in conn.execute(
            "select contact_id::text, numero_normalizado, fonte from public.contact_phones"):
        if k := chave(num):
            s["por_chave"][k].add(cid)
            if fonte == "Enriq. staging (whaticket) 2026-03-01":
                s["enriq_0103"].add(k)
    for emp, num in conn.execute("""select cp.company_id::text, cp.numero_normalizado from public.company_phones cp
            join public.companies c on c.id = cp.company_id where c.deleted_at is null"""):
        if k := chave(num):
            s["emp_por_chave"][k].add(emp)
    for r in conn.execute("""select id::text, bitrix_company_id, nome_crm, razao_social, nome_fantasia, website,
            singular_id::text, tipo_cooperativa from public.companies where deleted_at is null"""):
        s["empresas"][r[0]] = {"singular": r[6] if r[7] and r[6] else None}
        if r[1]:
            s["por_bitrix_emp"][int(r[1])] = r[0]
        pa = (r[7] or "").upper() in ("PA", "PAC")  # nome fantasia de PA é a cidade
        for nome in {n for n in (r[2], r[3], None if pa else r[4]) if n}:
            if n := nome_indexavel(nome):
                s["indice"][n].add(r[0])
        if d := dominio_site(r[5]):
            s["por_dominio"][d].add(r[0])
    for emp, email in conn.execute("""select ce.company_id::text, ce.email from public.company_emails ce
            join public.companies c on c.id = ce.company_id where c.deleted_at is null"""):
        if d := dominio_email(email):
            s["por_dominio"][d].add(emp)
    s["singular_de"] = {i: e["singular"] for i, e in s["empresas"].items()}
    return s


def vivo(s: dict, cid: str | None) -> str | None:
    """Contato ativo (segue o duplicate_of); None se excluído ou inexistente."""
    for _ in range(3):
        c = s["contatos"].get(cid or "")
        if not c or c["excluido"]:
            return None
        if not c["dup_de"]:
            return cid
        cid = c["dup_de"]
    return None


def empresa_de_ids(ids: set[str], s: dict, conf_unica: str) -> tuple[str | None, str | None]:
    ids = {i for i in ids if i in s["empresas"]}
    if len(ids) == 1:
        return next(iter(ids)), conf_unica
    raizes = {s["singular_de"].get(i) or i for i in ids}
    if len(raizes) == 1 and ids:
        return next(iter(raizes)), MEDIA
    return (None, BAIXA) if ids else (None, None)


def descobrir(g: dict, s: dict, bx_ct: dict, bx_emp: dict, backup: dict) -> dict:
    k, emp, nome, cargo = g["chave"], [], [], []
    contatos = {c for c in (vivo(s, x) for x in s["por_chave"].get(k, ())) if c}
    via = "singu_telefone" if contatos else None
    bitrix = bx_ct.get(k, [])
    fora_singu = []
    for b in bitrix:
        cid = vivo(s, s["por_bitrix_ct"].get(int(b["ID"])))
        if cid and not contatos:
            contatos.add(cid)
            via = "bitrix_contato_no_singu"
        elif not cid:
            fora_singu.append(b)
    if len(contatos) == 1 and (c := s["contatos"][next(iter(contatos))])["company_id"]:
        emp.append({"fonte": "singu_contato", "valor": c["company_id"], "conf": ALTA})
    e, cf = empresa_de_ids(s["emp_por_chave"].get(k, set()), s, ALTA)
    emp.append({"fonte": "singu_tel_empresa", "valor": e, "conf": cf})
    ids_bx = {s["por_bitrix_emp"].get(int(b["COMPANY_ID"])) for b in bitrix if str(b.get("COMPANY_ID") or "0") != "0"}
    e, cf = empresa_de_ids({i for i in ids_bx if i}, s, ALTA)
    emp.append({"fonte": "bitrix_contato", "valor": e, "conf": cf})
    e, cf = empresa_de_ids({s["por_bitrix_emp"].get(i) for i in bx_emp.get(k, ())} - {None}, s, ALTA)
    emp.append({"fonte": "bitrix_tel_empresa", "valor": e, "conf": cf})
    if b := backup.get(k):
        conf_bk = MEDIA if "phone" in (b["fonte"] or "") else BAIXA
        if b["company_id"] in s["empresas"]:
            emp.append({"fonte": "backup_staging", "valor": b["company_id"], "conf": conf_bk})
        if not contatos and (cid := vivo(s, b["contact_id"])) and conf_bk == MEDIA:
            g["contato_backup"] = cid
    partes = separar_nome(g["nome"], s["indice"])
    casados = {casar_empresa(p, s["indice"], s["singular_de"]) for p in partes["empresas"]}
    casados.discard((None, None))
    if len(casados) == 1:
        e, cf = next(iter(casados))
        emp.append({"fonte": "nome_whaticket", "valor": e, "conf": cf})
    elif len(casados) > 1:
        emp.append({"fonte": "nome_whaticket", "valor": None, "conf": BAIXA})
    if d := dominio_email(g.get("email")):
        e, cf = empresa_de_ids(s["por_dominio"].get(d, set()), s, ALTA)
        emp.append({"fonte": "email_dominio", "valor": e, "conf": cf})
    for b in bitrix[:1] if len({b["ID"] for b in bitrix}) == 1 else []:
        n = limpar_nome_pessoa(f"{b.get('NAME') or ''} {b.get('LAST_NAME') or ''}")
        nome.append({"fonte": "bitrix_contato", "valor": n or None, "conf": ALTA if n else None})
        cargo.append({"fonte": "bitrix_contato", "valor": cargo_bitrix(b), "conf": ALTA})
    if not nome_invalido(g["nome"], g["numero"]):
        nome.append({"fonte": "nome_whaticket", "valor": partes["pessoa"],
                     "conf": confianca_nome(partes["pessoa"], partes["soltos"])})
    cargo.append({"fonte": "nome_whaticket", "valor": partes["cargo"], "conf": MEDIA})
    alvo_emp = [c for c in emp if c["conf"]]
    return {"contatos": contatos, "via": via, "fora_singu": fora_singu,
            "empresa": melhor(alvo_emp), "empresa_ambigua": any(c["conf"] == BAIXA and not c["valor"] for c in emp),
            "nome": melhor(nome, rebaixar=False), "cargo": melhor(cargo, rebaixar=False)}


def aceita(campo: dict | None, incluir_media: bool) -> bool:
    return bool(campo) and ORDEM_CONF[campo["conf"]] >= ORDEM_CONF[MEDIA if incluir_media else ALTA]


def homonimo(d: dict, s: dict) -> tuple[str | None, bool]:
    """Contato já existente na empresa com o mesmo nome completo (id) ou só o mesmo primeiro nome."""
    if not (d["empresa"] and d["empresa"]["valor"] and d["nome"] and d["nome"]["valor"]):
        return None, False
    emp, nome = d["empresa"]["valor"], sem_acento(d["nome"]["valor"])
    iguais = s["nome_na_empresa"].get((emp, nome), set())
    if len(nome.split()) >= 2 and len(iguais) == 1:
        return next(iter(iguais)), False
    return None, bool(iguais or s["primeiro_na_empresa"].get((emp, nome.split()[0])))


def classificar(g: dict, d: dict, a, s: dict) -> tuple[str, str]:
    if len(d["contatos"]) > 1:
        return "contato_existente", "vários contatos com o número: nada gravado"
    if d["contatos"]:
        return "contato_existente", "completa vazio"
    if g.get("contato_backup"):
        return "revisao", "contato do backup sem o telefone hoje (média)"
    if d["fora_singu"]:
        return "aguarda_bitrix", "contato do Bitrix ainda fora do Singu"
    e = d["empresa"]
    if e and e["valor"]:
        grupo = "empresa_telefone" if e["fonte"] == "singu_tel_empresa" else "empresa_descoberta"
        if not aceita(e, a.incluir_media):
            return "revisao", f"empresa {e['conf']}"
        if not aceita(d["nome"], a.incluir_media):
            return "revisao", "sem nome confiável"
        mesmo, parecido = homonimo(d, s)
        if mesmo:  # a pessoa já está na empresa, sem este número: completa em vez de duplicar
            d["contatos"], d["via"] = {mesmo}, "mesmo_nome_na_empresa"
            return "contato_existente", "completa vazio"
        if parecido:
            return "revisao", "possível duplicado (mesmo primeiro nome na empresa)"
        return grupo, "cria contato na empresa"
    if d["empresa_ambigua"]:
        return "revisao", "empresa ambígua"
    if nome_invalido(g["nome"], g["numero"]):
        sub = "nome inválido"
    else:
        sub = "com atendimento" if g["tickets"] else "sem atendimento"
    return "sem_empresa", sub


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--entrada", type=Path, default=PADRAO / "whaticket_contacts_raw.json")
    ap.add_argument("--cache", type=Path, default=PADRAO / "cache")
    ap.add_argument("--backup", type=Path, default=PADRAO, help="pasta do staging_whaticket_contacts_rows.sql")
    ap.add_argument("--saida", type=Path, default=PADRAO / "simulacao")
    ap.add_argument("--atualizar-cache-bitrix", action="store_true")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=200)
    ap.add_argument("--incluir-media", action="store_true", help="grava também empresa/nome/cargo de confiança média")
    ap.add_argument("--criar-sem-empresa", action="store_true", help="DECISÃO DO DONO: cria contato sem empresa")
    ap.add_argument("--so-com-atendimento", action="store_true", help="com --criar-sem-empresa: só quem teve atendimento")
    ap.add_argument("--ultima-interacao", action="store_true", help="grava last_interaction_at onde está vazio")
    ap.add_argument("--preencher-empresa-vazia", action="store_true",
                    help="contato existente SEM empresa recebe a empresa descoberta (gera evento 'Mudança de empresa')")
    a = ap.parse_args()
    dsn = os.environ.get("SINGU_DB_URL")
    if not dsn:
        print("defina SINGU_DB_URL", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415 — só quando roda de verdade

    registros = json.loads(a.entrada.read_text(encoding="utf-8"))
    grupos, descarte = consolidar(registros)
    descarte["total_no_arquivo"] = len(registros)
    bx = carregar_bitrix(os.environ.get("BITRIX_MCP_URL") or os.environ.get("BITRIX_WEBHOOK_URL"),
                         a.cache, a.atualizar_cache_bitrix)
    bx_ct, bx_emp = indexar_bitrix(bx)
    backup = carregar_backup_staging(a.backup)
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont, fontes, acoes, extras = Counter(), defaultdict(Counter), [], Counter()
    plano, pessoas_novas, criados = [], {}, {}
    with psycopg.connect(dsn, autocommit=a.aplicar) as conn:  # aplicar: cada lote é uma transação
        if not a.aplicar:
            conn.execute("set transaction read only")
        s = carregar_singu(conn)
        for g in grupos.values():
            d = descobrir(g, s, bx_ct, bx_emp, backup)
            grupo, motivo = classificar(g, d, a, s)
            if grupo == "sem_empresa" and a.criar_sem_empresa and motivo != "nome inválido" \
                    and (motivo == "com atendimento" or not a.so_com_atendimento):
                grupo, motivo = "sem_empresa", f"{motivo}: cria sem empresa"
            cont[(grupo, motivo)] += 1
            for campo in ("empresa", "nome", "cargo"):
                f = d[campo]
                fontes[campo][(f["fonte"], f["conf"]) if f and f["valor"] else ("nenhuma", "-")] += 1
            alvo = next(iter(d["contatos"])) if len(d["contatos"]) == 1 else None
            if alvo:
                c = s["contatos"][alvo]
                extras["g1_via_" + (d["via"] or "?")] += 1
                extras["g1_telefone_a_incluir (número ainda não está no contato)"] += d["via"] != "singu_telefone"
                extras["g1_ja_enriquecido_0103"] += g["chave"] in s["enriq_0103"]
                extras["g1_sem_foto_e_whaticket_tem"] += (not c["foto"]) and g["tem_foto"]
                extras["g1_sem_ultima_interacao_e_whaticket_tem"] += (c["ultima"] is None) and bool(g["ultima_msg"])
                extras["g1_cargo_vazio_preenchivel"] += (not c["cargo"]) and aceita(d["cargo"], a.incluir_media)
                extras["g1_nome_vazio_preenchivel"] += (not c["nome"]) and aceita(d["nome"], a.incluir_media)
                extras["g1_empresa_conflita_com_descoberta"] += bool(
                    d["empresa"] and d["empresa"].get("conflito"))
                extras["g1_contato_sem_empresa_descoberta_alta (--preencher-empresa-vazia)"] += (
                    not c["company_id"]) and bool(d["empresa"] and d["empresa"]["valor"] and d["empresa"]["conf"] == ALTA)
            emp = d["empresa"]["valor"] if d["empresa"] else None
            fc = [x for c in ("empresa", "nome", "cargo")
                  for x in ((d[c]["fonte"], d[c]["conf"]) if d[c] and d[c]["valor"] else ("", ""))]
            acoes.append((g["ids"][0], len(g["ids"]), grupo, motivo, alvo or "", emp or "", *fc))
            if motivo == "cria contato na empresa":
                fontes["criação: empresa"][(d["empresa"]["fonte"], d["empresa"]["conf"])] += 1
            if motivo == "cria contato na empresa":  # 2 números da mesma pessoa nova: 1 contato só
                pessoa = (emp, sem_acento(d["nome"]["valor"]))
                if pessoa in pessoas_novas:
                    cont[(grupo, motivo)] -= 1
                    cont[(grupo, "mesma pessoa de outro número: só inclui o telefone")] += 1
                pessoas_novas.setdefault(pessoa, g["chave"])
            if motivo in ("completa vazio", "cria contato na empresa") or motivo.endswith("cria sem empresa"):
                plano.append((g, d, grupo, alvo, emp))
        nutricao = conn.execute(SQL_NUTRICAO_ATIVA, (DONO,)).fetchone()[0]
        feitos = Counter()
        if a.aplicar:
            if nutricao:
                print(f"ABORTADO: {nutricao} fluxo(s) de nutrição ativo(s) do dono — contato novo seria inscrito",
                      file=sys.stderr)
                return 3
            for ini in range(0, len(plano), a.lote):
                with conn.transaction():
                    for g, d, grupo, alvo, emp in plano[ini:ini + a.lote]:
                        nome = d["nome"]["valor"] if aceita(d["nome"], a.incluir_media) else None
                        cargo = d["cargo"]["valor"] if aceita(d["cargo"], a.incluir_media) else None
                        rastro = {"ids": g["ids"], "chave": g["chave"], "grupo": grupo, "em": agora,
                                  "fontes": {c: (d[c] or {}).get("fonte") for c in ("empresa", "nome", "cargo")}}
                        ultima = g["ultima_msg"] if a.ultima_interacao else None
                        if alvo:
                            emp_g1 = emp if a.preencher_empresa_vazia and aceita(d["empresa"], a.incluir_media) else None
                            r = completar_contato(conn, alvo, g["numero"], g["chave"], g["criado_em"], cargo=cargo,
                                                  nome=nome, ultima=ultima, rastro=rastro, company_id=emp_g1)
                            feitos["contato_completado"] += 1
                            feitos["telefone_incluido"] += r["telefone"]
                        elif emp and nome and (cid := criados.get((emp, sem_acento(nome)))):
                            feitos["telefone_na_mesma_pessoa"] += incluir_telefone(conn, cid, g["numero"], g["chave"], agora)
                        else:
                            novo = criar_contato(conn, DONO, emp, g["numero"], g["chave"], nome=nome,
                                                 cargo=cargo, ultima=ultima, rastro=rastro)
                            feitos["contato_criado" if novo else "ja_existia_pulado"] += 1
                            if novo and emp and nome:
                                criados[(emp, sem_acento(nome))] = novo
                print(f"lote {ini // a.lote + 1}: {dict(feitos)}", file=sys.stderr)
    escrever(a, grupos, descarte, cont, fontes, extras, acoes, plano, nutricao, feitos, bx, backup)
    return 0


def escrever(a, grupos, descarte, cont, fontes, extras, acoes, plano, nutricao, feitos, bx, backup) -> None:
    a.saida.mkdir(parents=True, exist_ok=True)
    with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["whaticket_id", "registros", "grupo", "acao", "contact_id", "company_id",
                    "empresa_fonte", "empresa_conf", "nome_fonte", "nome_conf", "cargo_fonte", "cargo_conf"])
        w.writerows(acoes)
    md = ["# Importação dos contatos do WhaTicket (exportação de 08/02/2026)", "",
          f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}**"
          f"{' · inclui confiança média' if a.incluir_media else ''}"
          f"{' · cria sem empresa' if a.criar_sem_empresa else ''}",
          f"- Registros no arquivo: **{descarte['total_no_arquivo']}**; números únicos válidos: **{len(grupos)}**",
          f"- Fora/consolidados: {', '.join(f'{k} {v}' for k, v in sorted(descarte.items()) if k != 'total_no_arquivo')}",
          f"- Bitrix: {'%d contatos e %d empresas lidos' % (len(bx['contatos']), len(bx['empresas'])) if bx else 'NÃO LIDO'}"
          f" · backup staging: {len(backup)} números com casamento antigo",
          f"- Fluxos de nutrição ativos do dono: {nutricao}", "",
          "## Grupos", "", "| grupo | detalhe | números |", "|---|---|---|"]
    md += [f"| {g} | {m} | {n} |" for (g, m), n in sorted(cont.items(), key=lambda x: (x[0][0], -x[1]))]
    md += ["", f"Gravações planejadas: **{len(plano)}** (contatos completados + criados).",
           f"Sem empresa depois de todas as fontes gratuitas: **{sum(n for (g, _), n in cont.items() if g == 'sem_empresa')}**"
           " (só serviço pago — Lusha/Apollo — acharia; não usado sem autorização)."]
    if feitos:
        md += [f"Gravado: {dict(feitos)}"]
    for campo in ("empresa", "nome", "cargo", "criação: empresa"):
        md += ["", f"## {campo.capitalize()} — fonte × confiança", "", "| fonte | confiança | números |", "|---|---|---|"]
        md += [f"| {fo} | {cf} | {n} |" for (fo, cf), n in fontes[campo].most_common()]
    md += ["", "## Contatos que já existem (grupo contato_existente)", ""]
    md += [f"- {k}: {v}" for k, v in sorted(extras.items())]
    (a.saida / "RELATORIO.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))


if __name__ == "__main__":
    sys.exit(main())
