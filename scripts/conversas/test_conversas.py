"""Testes das regras do extrator (exemplos sintéticos, sem dado real). Rodar:
python3 -m unittest discover -s scripts/conversas -p 'test_conversas.py'
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import conversas_texto as T  # noqa: E402
from conversas_consolida import ALTA, BAIXA, MEDIA, Evidencia, comparar, consolidar_campo  # noqa: E402
from conversas_empresas import IndiceEmpresas  # noqa: E402
from fonte_whaticket import saudacoes_atendente  # noqa: E402
from fontes_conversas import FonteWhaticket, chave_im, compactar_historico  # noqa: E402
from gravar_conversas import parametros  # noqa: E402

CNPJ_OK = "11222333000181"  # número de exemplo com dígitos verificadores válidos

EMAIL_HTML = """<html><head><style>p{color:red}</style></head><body>
<p>Bom dia, segue o pedido.</p><p>Atenciosamente,</p>
<p>Fernanda Teixeira Prado</p><p>Analista de Compras</p><p>Empresa Exemplo Alimentos Ltda</p>
<p>Tel: (62) 99876-5432 | www.exemploalimentos.com.br</p><p>CNPJ 11.222.333/0001-81</p>
<p>Esta mensagem pode conter informação confidencial.</p>
<div class="gmail_quote">Em seg., 1 de jan. de 2026 às 10:00, Vendedor Promo &lt;v@promobrindes.com.br&gt; escreveu:
<p>Atenciosamente, Vendedor</p></div></body></html>"""


class Texto(unittest.TestCase):
    def test_telefone(self):
        self.assertEqual(T.normalizar_br("+55 (62) 8876-5432"), "62988765432")  # celular antigo ganha o 9
        self.assertEqual(T.chave_tel("5562988765432"), T.chave_tel("6288765432"))
        self.assertIsNone(T.normalizar_br("(00) 1234-5678"))
        self.assertEqual(T.achar_telefones("Cel: 62 99876-5432 / Fixo (62) 3333-4444"), ["62998765432", "6233334444"])

    def test_cnpj(self):
        self.assertTrue(T.cnpj_valido(CNPJ_OK))
        self.assertFalse(T.cnpj_valido("11222333000182"))
        self.assertEqual(T.achar_cnpjs("CNPJ: 11.222.333/0001-81 e 11.111.111/1111-11"), [CNPJ_OK])

    def test_html_citacao_e_rodape(self):
        t = T.html_para_texto(EMAIL_HTML)
        topo, cit = T.separar_citacao(t)
        self.assertIn("Analista de Compras", topo)
        self.assertNotIn("Vendedor", topo)
        self.assertIn("Vendedor", cit)
        self.assertNotIn("confidencial", T.tirar_rodape_legal(topo))

    def test_citacao_outlook(self):
        t = "Ok, pode enviar.\nAna\n\nDe: Joao Silva <joao@empresa.com.br>\nEnviado: terça\nPara: x\nAssunto: y\ntexto antigo"
        topo, cit = T.separar_citacao(t)
        self.assertEqual(topo, "Ok, pode enviar.\nAna")
        self.assertEqual(T.cabecalhos_remetente(cit), [("Joao Silva", "joao@empresa.com.br")])

    def test_assinatura(self):
        topo = T.tirar_rodape_legal(T.separar_citacao(T.html_para_texto(EMAIL_HTML))[0])
        s = T.ler_assinatura(T.bloco_assinatura(topo))
        self.assertEqual(s["nome"], "Fernanda Teixeira Prado")
        self.assertEqual(s["cargo"], "Analista de Compras")
        self.assertIn("Empresa Exemplo Alimentos Ltda", s["empresas"])
        self.assertEqual(s["telefones"], ["62998765432"])
        self.assertEqual(s["sites"], ["exemploalimentos.com.br"])
        self.assertEqual(s["cnpjs"], [CNPJ_OK])

    def test_assinatura_sem_fecho_precisa_de_sinais(self):
        self.assertEqual(T.bloco_assinatura("Oi, tudo bem?\nPode mandar amanhã."), [])
        self.assertTrue(T.bloco_assinatura("Segue.\nCarla Mota\nCoordenadora de Marketing\n(11) 3333-2222"))

    def test_nome_e_cargo(self):
        self.assertEqual(T.nome_de_pessoa("MARIA DA SILVA"), "Maria da Silva")
        self.assertIsNone(T.nome_de_pessoa("Empresa Exemplo Ltda"))
        self.assertIsNone(T.nome_de_pessoa("Gerente Comercial"))
        self.assertIsNone(T.nome_de_pessoa("Maria"))
        self.assertEqual(T.nome_de_pessoa("Maria", permitir_um=True), "Maria")
        self.assertEqual(T.detectar_cargo("Compras"), "Compras")
        self.assertEqual(T.detectar_cargo("gerente de marketing"), "Gerente de Marketing")
        self.assertIsNone(T.detectar_cargo("Rua das Compras, 123"))

    def test_autoapresentacao(self):
        eh = lambda t: T.sem_acento(t).startswith("sicoob teste")  # noqa: E731
        a = T.autoapresentacoes("Boa tarde! Aqui é a Maria da Sicoob Teste, tudo bem?", eh)
        self.assertEqual((a[0]["nome"], a[0]["empresa"]), ("Maria", "Sicoob Teste"))
        a = T.autoapresentacoes("Meu nome é Maria da Silva e preciso de brindes", eh)
        self.assertEqual(a[0]["nome"], "Maria da Silva")
        a = T.autoapresentacoes("Olá, sou o João, comprador da Empresa Exemplo.", None)
        self.assertEqual((a[0]["nome"], a[0]["cargo"], a[0]["empresa"]), ("João", "Comprador", "Empresa Exemplo"))
        self.assertEqual(T.autoapresentacoes("aqui é atendido as 16h"), [])
        a = T.autoapresentacoes("Me chamo Carla Souza e faço parte do time de compras")
        self.assertEqual(a[0]["nome"], "Carla Souza")
        a = T.autoapresentacoes("Sou da Boa Nova Distribuidora da Marca", lambda t: t == "Marca")
        self.assertNotEqual(a[0]["empresa"], "Marca")
        a = T.autoapresentacoes("Aqui é a Lívia do time de logística")
        self.assertEqual(a[0]["nome"], "Lívia")
        a = T.autoapresentacoes("Falo da Empresa Exemplo e gostaria de um orçamento")
        self.assertEqual(a[0]["empresa"], "Empresa Exemplo")

    def test_perfil_whatsapp_e_prova(self):
        self.assertEqual(T.separar_nome_perfil("Ana - Compras | Sicoob Teste"),
                         {"nome": "Ana", "cargo": "Compras", "empresas": ["Sicoob Teste"]})
        self.assertEqual(len(T.prova("x" * 200)), 80)


def _indice():
    emp = [
        {"id": "e1", "nome_crm": "Empresa Exemplo Alimentos", "razao_social": "Empresa Exemplo Alimentos Ltda",
         "website": "www.exemploalimentos.com.br", "cnpj": "11.222.333/0001-81", "cnpj_base": "11222333"},
        {"id": "e2", "nome_crm": "Rede Teste - Goiânia/go", "website": "redeteste.com.br", "cnpj_base": "22333444", "is_matriz": True},
        {"id": "e3", "nome_crm": "Rede Teste - Anápolis/go", "website": "redeteste.com.br", "cnpj_base": "22333444", "matriz_id": "e2"},
        {"id": "s1", "nome_crm": "Sicoob Teste - 9999", "nome_fantasia": "Sicoob Teste", "tipo_cooperativa": "SINGULAR",
         "numero_cooperativa": "9999", "website": "www.sicoob.com.br/web/sicoobteste"},
        {"id": "p1", "nome_crm": "Sicoob Teste | PA Cidadela/GO - 03", "tipo_cooperativa": "PAC", "singular_id": "s1", "numero_cooperativa": "3"},
        {"id": "p2", "nome_crm": "Sicoob Teste | PA Vilarejo/GO - 04", "tipo_cooperativa": "PAC", "singular_id": "s1", "numero_cooperativa": "4"},
        {"id": "s2", "nome_crm": "Sicoob Centro - 8888", "tipo_cooperativa": "SINGULAR", "numero_cooperativa": "8888"},
    ]
    return IndiceEmpresas(emp, [("e1", "compras@exemploalimentos.com.br"), ("s1", "x@sicoob.com.br")], [("e2", "Goiânia")])


class Empresas(unittest.TestCase):
    def test_dominio_cnpj_nome(self):
        ind = _indice()
        self.assertEqual(ind.por_dominio_txt("ana@exemploalimentos.com.br"), ("e1", "exata"))
        self.assertEqual(ind.por_dominio_txt("ana@gmail.com"), (None, "nenhuma"))
        self.assertEqual(ind.por_dominio_txt("ana@sicoob.com.br"), (None, "nenhuma"))  # domínio do sistema
        self.assertEqual(ind.por_dominio_txt("ana@redeteste.com.br"), ("e2", "raiz"))  # rede -> matriz
        self.assertEqual(ind.por_cnpj_txt("11.222.333/0001-81"), ("e1", "exata"))
        self.assertEqual(ind.casar_nome("EMPRESA EXEMPLO ALIMENTOS LTDA."), ("e1", "exata"))
        self.assertEqual(ind.casar_nome("Goiânia"), (None, "nenhuma"))

    def test_cooperativa(self):
        ind = _indice()
        self.assertEqual(ind.casar_nome("Sicoob Teste"), ("s1", "exata"))
        self.assertEqual(ind.casar_nome("Sicoob 9999"), ("s1", "exata"))
        self.assertEqual(ind.casar_nome("Sicoob Teste - PA 03"), ("p1", "exata"))
        self.assertEqual(ind.casar_nome("Sicoob Teste Vilarejo"), ("p2", "exata"))
        self.assertEqual(ind.por_dominio_txt("www.sicoob.com.br/web/sicoobteste"), ("s1", "exata"))
        self.assertNotEqual(ind.casar_nome("Centro Cooperativo Sicoob")[0], "s2")  # 'centro' é genérico


def ev(campo, valor, tipo, msg, exibir=None, q="exata"):
    return Evidencia(campo, valor, exibir or valor, tipo, "teste", msg, "prova", q)


class Consolidacao(unittest.TestCase):
    def test_confianca(self):
        self.assertEqual(consolidar_campo([ev("empresa", "e1", "assinatura", "m1"), ev("empresa", "e1", "assinatura", "m2")])["conf"], ALTA)
        self.assertEqual(consolidar_campo([ev("empresa", "e1", "assinatura", "m1")])["conf"], MEDIA)
        self.assertEqual(consolidar_campo([ev("empresa", "e1", "dominio", "dominio")])["conf"], ALTA)
        self.assertEqual(consolidar_campo([ev("empresa", "e1", "cadastro_bitrix", "c1")])["conf"], BAIXA)
        self.assertEqual(consolidar_campo([ev("empresa", "e1", "dominio", "dominio", q="raiz")])["conf"], BAIXA)
        r = consolidar_campo([ev("empresa", "e1", "assinatura", "m1"), ev("empresa", "e2", "assinatura", "m2")])
        self.assertEqual((r["conf"], r["conflito"]), (BAIXA, True))

    def test_nome_parcial_soma(self):
        r = consolidar_campo([ev("nome", "ana", "autoapresentacao", "m1", "Ana"),
                              ev("nome", "ana lima", "assinatura", "m2", "Ana Lima")])
        self.assertEqual((r["exibir"], r["conf"], r["conflito"]), ("Ana Lima", ALTA, False))

    def test_cadastro_nao_basta_para_alta(self):
        r = consolidar_campo([ev("nome", "ana lima", "cadastro_bitrix", "c1", "Ana Lima"),
                              ev("nome", "ana lima", "perfil_whatsapp", "m1", "Ana Lima")])
        self.assertEqual(r["conf"], MEDIA)

    def test_comparar(self):
        p = {"valor": "e1", "exibir": "Ana Lima", "conf": ALTA}
        self.assertEqual(comparar("nome", p, {"nome": "Sem nome"}), "preenche_vazio")
        self.assertEqual(comparar("nome", p, {"nome": "Ana Paula"}), "confirma")
        self.assertEqual(comparar("nome", p, {"nome": "Bruno"}), "diverge")
        self.assertEqual(comparar("empresa", p, {"company_id": None}), "preenche_vazio")
        self.assertEqual(comparar("empresa", p, {"company_id": "e9"}), "diverge")
        self.assertEqual(comparar("cargo", {"exibir": "Analista de Compras"}, {"cargo": ""}), "preenche_vazio")
        self.assertEqual(comparar("empresa", p, None), "sem_contato")


class Fontes(unittest.TestCase):
    def test_chave_im(self):
        self.assertEqual(chave_im("imol|conector_x|10|wapp.5562998765432|123"), ("tel", "6298765432"))
        self.assertEqual(chave_im("imol|facebook|2|abc123|9")[0], "im")

    def test_compactar_historico(self):
        d = {"result": {"chatId": 7, "users": {"55": {"name": "Ana Cliente", "connector": True}},
                        "message": {"2": {"id": "2", "senderid": "55", "text": "[b]Oi[/b], aqui é a Ana"},
                                    "1": {"id": "1", "senderid": "0", "text": "sessão iniciada"},
                                    "3": {"id": "3", "senderid": "14", "text": "Olá Ana"}}}}
        c = compactar_historico("99", d)
        self.assertEqual([m["autor"] for m in c["msgs"]], ["sistema", "cliente", "operador"])
        self.assertEqual(c["cliente_nome"], "Ana Cliente")
        self.assertNotIn("[b]", c["msgs"][1]["texto"])


    def test_saudacao_atendente(self):
        self.assertEqual(saudacoes_atendente(["Olá Fernanda, tudo bem?", "Bom dia! Aqui é a Joana, da Promo", "oi"]), ["Fernanda"])

    def test_whaticket_cache(self):
        import gzip
        import json
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            reg = {"ticket_id": "t1", "numero": "5562998765432", "contato_nome": "Ana - Compras", "contato_email": None,
                   "criado": "2026-01-01", "midia": 2, "msgs": [
                       {"de_nos": False, "nota": False, "data": "1", "texto": "Sou a Ana, da Empresa Exemplo"},
                       {"de_nos": True, "nota": True, "data": "2", "texto": "nota interna"},
                       {"de_nos": True, "nota": False, "data": "3", "texto": "Olá Ana, tudo bem?"}]}
            with gzip.open(Path(d) / "mensagens.jsonl.gz", "wt") as f:
                f.write(json.dumps(reg) + "\n")
            m = next(FonteWhaticket(Path(d)).mensagens())
            self.assertEqual((m.pessoas, m.texto, m.texto_atendente, m.tipo_perfil),
                             ([("tel", "6298765432")], "Sou a Ana, da Empresa Exemplo", ["Olá Ana, tudo bem?"], "cadastro_whaticket"))
        self.assertEqual(FonteWhaticket(None).situacao[:7], "aguarda")


class Gravacao(unittest.TestCase):
    def test_parametros(self):
        ln = {"contato_singu": "c1", "chave_tipo": "email", "chave": "a@x.com",
              "aplicavel": {"nome": {"valor": "Ana Paula Lima", "tipo": "assinatura", "n": 2, "prova": "p"},
                            "empresa": {"valor": "e1", "tipo": "dominio", "n": 1, "prova": "p"}}}
        p = parametros(ln, "2026-12-08T00:00:00+00:00")
        self.assertEqual((p["first"], p["last"], p["company_id"], p["cargo"]), ("Ana", "Paula Lima", "e1", None))
        self.assertIsNone(parametros({**ln, "contato_singu": "varios"}, "x"))
        self.assertIsNone(parametros({**ln, "aplicavel": {}}, "x"))


if __name__ == "__main__":
    unittest.main()
