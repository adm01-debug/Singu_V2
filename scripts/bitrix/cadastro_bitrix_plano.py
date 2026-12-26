"""Leitura do Bitrix e do Singu e planejamento do importador de cadastro (sem escrita).
Veja importar_cadastro_bitrix.py para as regras de cada bloco."""
from __future__ import annotations

import datetime as dt
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

import cadastro_bitrix_regras as R
from importar_ficha_pessoal_bitrix import UF_PESSOA_INTERNA, b24, nao_vazio

USER_ID_IMPORTACAO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes"
DATA_MIGRACAO = "2026-02-04"
UF_CPF_CONTATO = ("UF_CRM_1758904215938", "UF_CRM_1758981551164")
UF_EMP = {"cnpj": ("UF_CRM_1755645262242", "UF_CRM_1755634856800"),
          "razao": ("UF_CRM_1755645242129", "UF_CRM_1759105893881"),
          "fantasia": ("UF_CRM_1755645232255", "UF_CRM_1759105742247"),
          "ie": ("UF_CRM_1758761824", "UF_CRM_1755651741382"),
          "carteira": ("UF_CRM_1755638597",)}
SEL_CONTATO = ["ID", "NAME", "SECOND_NAME", "LAST_NAME", "COMPANY_ID", "ASSIGNED_BY_ID", "DATE_CREATE",
               "DATE_MODIFY", "EMAIL", "PHONE", *UF_PESSOA_INTERNA, *UF_CPF_CONTATO]
SEL_EMPRESA = ["ID", "TITLE", "COMPANY_TYPE", "ASSIGNED_BY_ID", "DATE_CREATE", "DATE_MODIFY", "EMAIL", "PHONE",
               "WEB", *sorted({u for us in UF_EMP.values() for u in us})]
SEL_REQ = ["ID", "ENTITY_TYPE_ID", "ENTITY_ID", "PRESET_ID", "ACTIVE", "SORT", "RQ_COMPANY_NAME",
           "RQ_COMPANY_FULL_NAME", "RQ_CNPJ", "RQ_STATE_REG", "RQ_MNPL_REG", "RQ_CPF"]
# coluna do Singu -> (campo do requisito, chave de UF_EMP usada na falta dele, posição em s["emp"]).
# Medido em 08/12/2026: 49.125 dos 49.274 requisitos de empresa são só endereço (preset "Pessoa jurídica
# (US)", ADDRESS_ONLY) e só 1 tem RQ_CNPJ; o dado fiscal está nos campos do card (CNPJ (C)/(F) etc.).
CAMPOS_FISCAIS = {"cnpj": ("RQ_CNPJ", "cnpj", 3), "inscricao_estadual": ("RQ_STATE_REG", "ie", 4),
                  "inscricao_municipal": ("RQ_MNPL_REG", None, 5), "razao_social": ("RQ_COMPANY_NAME", "razao", 6),
                  "nome_fantasia": (None, "fantasia", 11)}


def ler(url: str, metodo: str, select: list[str], cache: Path | None) -> list[dict]:
    """Lista inteira paginando por ID (start=-1, filtro >ID); grava/relê JSONL em --cache."""
    arq = cache / f"{metodo}.jsonl" if cache else None
    if arq and arq.exists():
        return [json.loads(linha) for linha in arq.open(encoding="utf-8")]
    itens, ultimo = [], 0
    while True:
        r = b24(url, metodo, {"select": select, "order": {"ID": "ASC"}, "filter": {">ID": ultimo},
                              "start": -1})["result"]
        if not r:
            break
        itens += r
        ultimo = int(r[-1]["ID"])
        print(f"bitrix {metodo}: {len(itens)}", file=sys.stderr)
    if arq:
        arq.parent.mkdir(parents=True, exist_ok=True)
        with arq.open("w", encoding="utf-8") as f:
            f.writelines(json.dumps(i, ensure_ascii=False) + "\n" for i in itens)
    return itens


def ler_apagados(caminhos: list[Path]) -> tuple[set[int], dict[int, str]]:
    """Ids do Bitrix dos contatos apagados de propósito e o sobrevivente (duplicate_of) quando há."""
    ids, sobrevivente = set(), {}
    for p in caminhos:
        txt = p.read_text(encoding="utf-8")
        if p.suffix == ".json":
            for r in json.loads(txt):
                if bid := R.inteiro(r.get("bitrix_id") or r.get("bitrix_contact_id")):
                    ids.add(bid)
                    if r.get("duplicate_of"):
                        sobrevivente.setdefault(bid, r["duplicate_of"])
        else:  # INSERT do _backup_contacts_duplicados: (id, company_id, bitrix_contact_id, ...)
            ids |= {int(b.strip("'")) for b in re.findall(
                r"\('[0-9a-f-]{36}', (?:null|'[0-9a-f-]{36}'), ('?\d+'?), ", txt)}
    return ids, sobrevivente


def carregar_singu(conn) -> dict:
    s = {"cols": {r[0] for r in conn.execute("select column_name from information_schema.columns "
                                             "where table_schema='public' and table_name='companies'")}}
    extra = ", bitrix_requisite_id" if "bitrix_requisite_id" in s["cols"] else ", null"
    s["emp"] = conn.execute(
        "select id::text, bitrix_company_id, deleted_at is not null, cnpj, inscricao_estadual, inscricao_municipal, "
        f"razao_social, bitrix_created_at is null, bitrix_updated_at is null, cnpj_base{extra}, nome_fantasia "
        "from public.companies"
    ).fetchall()
    s["con"] = conn.execute(
        "select id::text, bitrix_contact_id, deleted_at is not null or coalesce(is_duplicate,false), cpf, email, phone, "
        "whatsapp, bitrix_created_at is null from public.contacts").fetchall()
    s["con_email"] = conn.execute("select contact_id::text, lower(email) from public.contact_emails").fetchall()
    s["con_fone"] = conn.execute("select contact_id::text, numero_normalizado from public.contact_phones").fetchall()
    s["users"] = {r[0]: (r[1], r[2]) for r in conn.execute("select id, coalesce(is_vendedor,false), name from public.users")}
    removidos = conn.execute(
        "select table_name, coalesce(old_data->>'bitrix_contact_id', old_data->>'bitrix_company_id') from public.audit_log "
        "where table_name in ('contacts','companies') "
        "and coalesce(old_data->>'bitrix_contact_id', old_data->>'bitrix_company_id') is not null "
        "and (action = 'DELETE' or coalesce(new_data->>'bitrix_contact_id', new_data->>'bitrix_company_id') is null)"
    ).fetchall()
    s["removidos"] = {t: {int(b) for tt, b in removidos if tt == t and b.isdigit()} for t in ("contacts", "companies")}
    return s


class Plano:
    def __init__(self):
        self.acoes = []  # (entidade, id_singu, id_bitrix, campo, acao) — sem dado pessoal
        self.cont = defaultdict(Counter)
        self.emp_criar, self.emp_vincular, self.emp_preencher = [], [], []
        self.con_criar, self.con_vincular, self.con_datas = [], [], []

    def anota(self, ent, sid, bid, campo, acao, grupo="geral"):
        self.acoes.append((ent, sid or "", bid or "", campo, acao))
        self.cont[f"{ent}:{grupo}"][acao] += 1


def planejar_empresas(p: Plano, emps, reqs_por_emp, s, args) -> dict[int, str]:
    """Blocos 1, 2 e 4 (empresas). Devolve id Bitrix -> id Singu (existentes + vinculadas)."""
    por_bitrix, idx_cnpj, vinculo = {}, defaultdict(set), {}
    for r in s["emp"]:
        sid, bid, apagada, cnpj = r[0], r[1], r[2], R.digitos(r[3])
        vinculo[sid] = bid
        if bid is not None:
            por_bitrix[bid] = r
        if not apagada and R.cnpj_valido(cnpj):
            idx_cnpj[cnpj].add(sid)
    mapa = {bid: r[0] for bid, r in por_bitrix.items() if not r[2]}
    migr = dt.date.fromisoformat(args.data_migracao)
    for e in sorted(emps, key=lambda x: int(x["ID"])):
        bid = int(e["ID"])
        reqs = reqs_por_emp.get(bid, [])
        principal = R.requisito_principal(reqs)
        if bid in por_bitrix:
            if por_bitrix[bid][2]:
                p.anota("empresa", por_bitrix[bid][0], bid, "-", "excluída no Singu (mantida)", "existente")
            continue
        cnpj, origem = R.cnpj_da_empresa(e, reqs, UF_EMP["cnpj"])
        grupo = R.classifica_empresa(e.get("TITLE"), cnpj, removida=bid in s["removidos"]["companies"])
        antes = "antes" if (e.get("DATE_CREATE") or "9")[:10] < migr.isoformat() else "depois"
        p.cont["empresa:criada_no_bitrix"][f"{grupo}|{antes}"] += 1
        if origem:
            p.cont["empresa:origem_cnpj"][origem] += 1
        if grupo == "removida_no_singu":
            p.anota("empresa", None, bid, "-", "não recria (removida no Singu)", grupo)
            continue
        acao, alvo = R.resolve_duplicata(idx_cnpj.get(cnpj, set()) if R.cnpj_valido(cnpj) else set(), vinculo)
        if acao == "vincular":
            vinculo[alvo], mapa[bid] = bid, alvo
            p.emp_vincular.append((alvo, bid))
            p.anota("empresa", alvo, bid, "bitrix_company_id", "vincula por CNPJ", grupo)
        elif acao in ("duplicata_bitrix", "ambiguo"):
            p.anota("empresa", alvo if acao == "duplicata_bitrix" else None, bid, "cnpj",
                    "não cria: CNPJ já em outra empresa do Bitrix" if acao == "duplicata_bitrix"
                    else "não cria: CNPJ em várias empresas do Singu", grupo)
        elif grupo not in args.grupos_empresa:
            p.anota("empresa", None, bid, "-", "não cria (grupo fora do padrão)", grupo)
        else:
            p.emp_criar.append(nova_empresa(e, principal, cnpj, s, args))
            vinculo[f"novo:{bid}"] = bid
            if R.cnpj_valido(cnpj):
                idx_cnpj[cnpj].add(f"novo:{bid}")
            p.anota("empresa", None, bid, "-", "cria", grupo)
    # Bloco 2 (dados fiscais) e 4 (datas) nas empresas que já estão no Singu ou foram vinculadas agora.
    atuais = {r[0]: r for r in s["emp"]}
    bitrix = {int(e["ID"]): e for e in emps}
    for bid, sid in mapa.items():
        r, e = atuais[sid], bitrix.get(bid)
        if e is None:
            p.anota("empresa", sid, bid, "-", "id do Bitrix não existe mais no Bitrix", "existente")
            continue
        campos = {}
        principal = R.requisito_principal(reqs_por_emp.get(bid, []))
        for col, (rq, uf, pos) in CAMPOS_FISCAIS.items():
            novo, origem = valor_fiscal(e, principal, col, rq, uf)
            res = R.divergencia(r[pos], novo, col)
            if col == "cnpj" and res == "preenche":
                # Em 08-09/12 este preenchimento repetiu 213 CNPJs que já estavam em outra ficha viva.
                if idx_cnpj.get(R.digitos(novo), set()) - {sid}:
                    res = "não preenche: CNPJ já em outra empresa"
                    p.anota("empresa", sid, bid, col, res, "fiscal")
                else:
                    idx_cnpj[R.digitos(novo)].add(sid)
            p.cont["fiscal:campos"][f"{col}|{res}"] += 1
            if res == "preenche":
                p.cont["fiscal:origem"][f"{col}|{origem}"] += 1
                campos[col] = novo
                if col == "cnpj" and not R.texto(r[9]):
                    campos["cnpj_base"] = R.digitos(novo)[:8]
            if res in ("preenche", "divergente"):
                p.anota("empresa", sid, bid, col, res, "fiscal")
        if principal:
            if "bitrix_requisite_id" in s["cols"] and r[10] is None:
                campos["bitrix_requisite_id"] = int(principal["ID"])
            cnpjs = {R.digitos(q.get("RQ_CNPJ")) for q in reqs_por_emp[bid] if R.digitos(q.get("RQ_CNPJ"))}
            if len(cnpjs) > 1:
                p.anota("empresa", sid, bid, "cnpj", "vários requisitos com CNPJ diferente", "fiscal")
        if r[7] and e.get("DATE_CREATE"):
            campos["bitrix_created_at"] = e["DATE_CREATE"]
            p.cont["datas"]["empresa bitrix_created_at"] += 1
        if r[8] and e.get("DATE_MODIFY"):
            campos["bitrix_updated_at"] = e["DATE_MODIFY"]
            p.cont["datas"]["empresa bitrix_updated_at"] += 1
        if campos:
            p.emp_preencher.append((sid, bid, campos))
    return mapa


def valor_fiscal(e: dict, principal: dict | None, col: str, rq: str | None, uf: str | None) -> tuple[str, str]:
    """(valor, origem): requisito do Bitrix; na falta, campos do card (C) e depois (F). CNPJ só se válido."""
    candidatos = [(R.texto((principal or {}).get(rq)), "requisito")] if rq else []
    candidatos += [(R.texto(e.get(u)), "campo_uf") for u in (UF_EMP[uf] if uf else ())]
    for v, origem in candidatos:
        if col == "cnpj":
            v = R.formata_cnpj(R.digitos(v)) if R.cnpj_valido(R.digitos(v)) else ""
        if v:
            return v, origem
    return "", ""


def nova_empresa(e, principal, cnpj, s, args) -> dict:
    uf = lambda chave: next((R.texto(e.get(u)) for u in UF_EMP[chave] if R.texto(e.get(u))), "")  # noqa: E731
    tipo = R.texto(e.get("COMPANY_TYPE"))
    emails, fones = R.meios_contato(e)
    vend = R.inteiro(e.get(UF_EMP["carteira"][0])) or R.inteiro(e.get("ASSIGNED_BY_ID"))
    eh_vendedor = vend in s["users"] and s["users"][vend][0]
    return {
        "bitrix_company_id": int(e["ID"]), "nome_crm": R.texto(e.get("TITLE")),
        "razao_social": R.texto((principal or {}).get("RQ_COMPANY_NAME")) or uf("razao") or None,
        "nome_fantasia": uf("fantasia") or None,
        "cnpj": R.formata_cnpj(cnpj) if R.cnpj_valido(cnpj) else None,
        "cnpj_base": cnpj[:8] if R.cnpj_valido(cnpj) else None,
        "inscricao_estadual": R.texto((principal or {}).get("RQ_STATE_REG")) or uf("ie") or None,
        "inscricao_municipal": R.texto((principal or {}).get("RQ_MNPL_REG")) or None,
        "website": next(iter(R.multicampo(e, "WEB")), None),
        "is_customer": tipo not in ("SUPPLIER", "1"), "is_supplier": tipo == "SUPPLIER", "is_carrier": tipo == "1",
        "bitrix_created_at": e.get("DATE_CREATE") or None, "bitrix_updated_at": e.get("DATE_MODIFY") or None,
        "bitrix_requisite_id": int(principal["ID"]) if principal else None,
        "emails": emails, "fones": fones,
        "vendedor": (vend, s["users"][vend][1]) if eh_vendedor and args.carteira == "responsavel-bitrix" else None,
        "carteira_bitrix": "vendedor no Singu" if eh_vendedor else ("responsável não é vendedor" if vend else "sem responsável"),
    }


def planejar_contatos(p: Plano, cons, reqs_por_con, s, mapa_emp, apagados, sobrevivente, args):
    vivos, vinculo, por_bitrix = set(), {}, {}
    idx = {"email": defaultdict(set), "fone": defaultdict(set), "cpf": defaultdict(set)}
    for sid, bid, morto, cpf, em, fone, wpp, sem_data in s["con"]:
        vinculo[sid] = bid
        if bid is not None:
            por_bitrix.setdefault(bid, []).append((sid, morto, sem_data))
        if morto:
            continue
        vivos.add(sid)
        if R.cpf_valido(R.digitos(cpf)):
            idx["cpf"][R.digitos(cpf)].add(sid)
        if e := R.email(em):
            idx["email"][e].add(sid)
        for t in (fone, wpp):
            if n := R.telefone(t):
                idx["fone"][n].add(sid)
    for sid, e in s["con_email"]:
        if sid in vivos and (e := R.email(e)):
            idx["email"][e].add(sid)
    for sid, n in s["con_fone"]:
        if sid in vivos and (n := R.telefone(n)):
            idx["fone"][n].add(sid)
    for c in sorted(cons, key=lambda x: int(x["ID"])):
        bid = int(c["ID"])
        if bid in por_bitrix:
            for sid, morto, sem_data in por_bitrix[bid]:
                if not morto and sem_data and c.get("DATE_CREATE"):
                    p.con_datas.append((sid, c["DATE_CREATE"]))
                    p.cont["datas"]["contato bitrix_created_at"] += 1
            continue
        interno = any(nao_vazio(c.get(u)) for u in UF_PESSOA_INTERNA)
        grupo = R.classifica_contato(c, interno=interno, apagado=bid in apagados,
                                     removido=bid in s["removidos"]["contacts"])
        emails, fones = R.meios_contato(c)
        antes = "antes" if (c.get("DATE_CREATE") or "9")[:10] < args.data_migracao else "depois"
        p.cont["contato:criado_no_bitrix"][f"{grupo}|{antes}"] += 1
        dados = {"bitrix_id": bid, "bitrix_created_at": c.get("DATE_CREATE") or None, "emails": [], "fones": []}
        if grupo == "pessoa_interna":
            p.anota("contato", None, bid, "-", "fora (pessoa interna)", grupo)
            continue
        if grupo in ("apagado_21_03", "removido_no_singu"):
            sob = sobrevivente.get(bid)
            if sob in vivos and vinculo.get(sob) is None:
                vinculo[sob] = bid
                p.con_vincular.append((sob, {**dados, "emails": emails, "fones": fones}, "sobrevivente"))
                p.anota("contato", sob, bid, "bitrix_contact_id", "vincula no sobrevivente da duplicata", grupo)
            else:
                p.anota("contato", sob if sob in vivos else None, bid, "-",
                        "não recria (sobrevivente já tem id do Bitrix)" if sob in vivos else "não recria", grupo)
            continue
        cpfs = {R.digitos(c.get(u)) for u in UF_CPF_CONTATO} | {R.digitos(q.get("RQ_CPF")) for q in reqs_por_con.get(bid, [])}
        forte = set().union(*(idx["email"].get(e, set()) for e in emails if not R.email_generico(e)),
                            *(idx["cpf"].get(d, set()) for d in cpfs if R.cpf_valido(d)),
                            *(idx["fone"].get(f, set()) for f in fones if R.celular(f)))
        fixo = set().union(*(idx["fone"].get(f, set()) for f in fones if not R.celular(f)))
        acao, alvo = R.resolve_duplicata(forte, vinculo)
        if acao == "criar" and fixo:
            acao = "ambiguo_fixo"
        if acao == "vincular":
            vinculo[alvo] = bid
            p.con_vincular.append((alvo, dados, "duplicata"))
            p.anota("contato", alvo, bid, "bitrix_contact_id", "vincula por e-mail/CPF/celular", grupo)
        elif acao != "criar":
            p.anota("contato", alvo if acao == "duplicata_bitrix" else None, bid, "-", {
                "duplicata_bitrix": "não cria: já existe com outro id do Bitrix",
                "ambiguo": "não cria: bate com vários contatos do Singu",
                "ambiguo_fixo": "não cria: só o telefone fixo bate"}[acao], grupo)
        elif grupo not in args.grupos_contato:
            p.anota("contato", None, bid, "-", "não cria (grupo fora do padrão)", grupo)
        else:
            primeiro, ultimo = R.nome_contato(c)
            emp_bid = R.inteiro(c.get("COMPANY_ID"))
            assinado = R.inteiro(c.get("ASSIGNED_BY_ID"))
            onde = ("empresa no Singu" if emp_bid in mapa_emp else
                    "empresa criada nesta importação" if any(x["bitrix_company_id"] == emp_bid for x in p.emp_criar)
                    else "sem empresa no Singu")
            p.cont["contato:empresa_do_novo"][onde] += 1
            p.con_criar.append({**dados, "first_name": primeiro, "last_name": ultimo, "emails": emails,
                                "fones": fones, "company_bitrix_id": emp_bid,
                                "assigned_by_id": assinado if assinado in s["users"] else None,
                                "bitrix_assigned_by_id": assinado})
            novo = f"novo:{bid}"
            vinculo[novo] = bid
            for e in emails:
                if not R.email_generico(e):
                    idx["email"][e].add(novo)
            for f in fones:
                idx["fone"][f].add(novo)
            p.anota("contato", None, bid, "-", "cria", grupo)
