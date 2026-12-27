"""Testes da correção da hierarquia das cooperativas. Dados inventados.

A parte de gravação só roda com PG_TESTE_URL num banco descartável com as migrations do repositório. Nunca em produção.
"""
import csv
import os
import subprocess
import sys
import tempfile
import unittest
import uuid
from pathlib import Path

import corrigir_hierarquia as H

URL = os.environ.get("PG_TESTE_URL")
COLS = "empresa_id;nome;tipo;campo_a_corrigir;pai_atual_id;pai_atual;pai_correto_id;pai_correto;motivo;confianca".split(";")


def linha(emp, campo, atual, certo, motivo="pai é outra cooperativa", confianca="alta"):
    return dict(zip(COLS, [emp, "X", H.NIVEL[campo][0], campo, atual or "", "", certo or "", "", motivo, confianca]))


def planilha(pasta: Path, linhas) -> Path:
    arq = pasta / "correcoes.csv"
    with arq.open("w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, COLS, delimiter=";"); w.writeheader(); w.writerows(linhas)
    return arq


def empresa(tipo, singular=None, central=None, arquivada=False):
    return {"tipo": tipo, "singular_id": singular, "central_id": central, "arquivada": arquivada, "nome": "X"}


class Decisao(unittest.TestCase):
    EMP = {"pa": empresa("PAC", "errada"), "errada": empresa("SINGULAR"), "certa": empresa("SINGULAR", central="c"),
           "c": empresa("CENTRAL"), "velha": empresa("SINGULAR", arquivada=True), "outro_pa": empresa("PAC")}

    def test_aplica_so_quando_o_pai_ainda_e_o_que_a_analise_viu(self):
        self.assertEqual(H.avaliar(linha("pa", "singular_id", "errada", "certa"), self.EMP), "aplicar")
        self.assertEqual(H.avaliar(linha("pa", "singular_id", None, "certa"), self.EMP), "o pai mudou depois da análise")
        self.assertEqual(H.avaliar(linha("pa", "singular_id", "c", "errada"), self.EMP), "já certa")

    def test_pai_arquivado_ausente_ou_de_outro_nivel_nao_entra(self):
        self.assertEqual(H.avaliar(linha("pa", "singular_id", "errada", "velha"), self.EMP), "pai correto não existe no Singu")
        self.assertEqual(H.avaliar(linha("pa", "singular_id", "errada", None), self.EMP), "pai correto não existe no Singu")
        self.assertEqual(H.avaliar(linha("pa", "singular_id", "errada", "outro_pa"), self.EMP), "pai correto não é do nível certo")
        self.assertEqual(H.avaliar(linha("certa", "central_id", "c", "errada"), self.EMP), "pai correto não é do nível certo")
        self.assertEqual(H.avaliar(linha("certa", "singular_id", None, "errada"), self.EMP), "deixou de ser PAC")

    def test_media_e_repetida_ficam_de_fora(self):
        with tempfile.TemporaryDirectory() as d:
            arq = planilha(Path(d), [linha("a", "singular_id", None, "x"), linha("b", "singular_id", None, "x", confianca="media"),
                                     linha("c", "singular_id", None, "x", motivo=H.REPETIDA)])
            self.assertEqual([r["empresa_id"] for r in H.ler(arq, False)[0]], ["a"])
            self.assertEqual([r["empresa_id"] for r in H.ler(arq, True)[0]], ["a", "c"])
            with self.assertRaises(ValueError):
                H.ler(planilha(Path(d), [linha("a", "singular_id", None, "x")] * 2), False)

    def test_recusa_producao_sem_confirmacao(self):
        r = subprocess.run([sys.executable, H.__file__, "--correcoes", "x", "--saida", "y", "--aplicar"], capture_output=True, text=True,
                           env={**os.environ, "SINGU_DB_URL": f"postgresql://x@db.{H.REF_PRODUCAO}.supabase.co/postgres"})
        self.assertEqual((r.returncode, "RECUSADO" in r.stderr), (3, True))


@unittest.skipUnless(URL, "defina PG_TESTE_URL (banco descartável com as migrations)")
class Gravacao(unittest.TestCase):
    def setUp(self):
        import psycopg
        self.assertNotIn(H.REF_PRODUCAO, URL)
        self.c = psycopg.connect(URL, autocommit=True); self.addCleanup(self.c.close)
        self.d = Path(tempfile.mkdtemp())
        n = lambda tipo, s=None, c=None: str(self.c.execute(  # noqa: E731
            "insert into public.companies (nome_crm, tipo_cooperativa, singular_id, central_id) values (%s, %s, %s, %s) returning id",
            (f"Prova {uuid.uuid4()}", tipo, s, c)).fetchone()[0])
        self.c1, self.c2 = n("CENTRAL"), n("CENTRAL")
        self.errada, self.certa, self.sem_central = n("SINGULAR", c=self.c1), n("SINGULAR", c=self.c1), n("SINGULAR")
        self.pa1, self.pa2, self.pa3 = n("PAC", self.errada, self.c1), n("PAC", self.errada), n("PAC")
        self.linhas = [linha(self.pa1, "singular_id", self.errada, self.certa), linha(self.pa2, "singular_id", self.errada, self.sem_central),
                       linha(self.pa3, "singular_id", None, self.certa), linha(self.certa, "central_id", self.c1, self.c2)]

    def roda(self, *extra):
        r = subprocess.run([sys.executable, "-s", H.__file__, *map(str, extra)], env={**os.environ, "SINGU_DB_URL": URL}, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def corrige(self, *extra):
        return self.roda("--correcoes", planilha(self.d, self.linhas), "--saida", self.d / "s", *extra)

    def pais(self, *ids):
        return [tuple(str(v) if v else None for v in self.c.execute("select singular_id, central_id from public.companies where id = %s", (i,)).fetchone()) for i in ids]

    def test_corrige_com_a_central_nova_e_volta(self):
        todos = (self.pa1, self.pa2, self.pa3, self.certa); antes = self.pais(*todos)
        self.corrige(); self.assertEqual(self.pais(*todos), antes, "simulação não grava")
        self.corrige("--aplicar")
        self.assertEqual(self.pais(*todos), [(self.certa, self.c2), (self.sem_central, None), (self.certa, self.c2), (None, self.c2)])
        self.assertIn("singular do PA: já certa | 3", self.corrige("--aplicar"))
        self.assertEqual(len(list((self.d / "s").glob("retrato-*.jsonl"))), 1, "repetir não gera retrato")
        self.roda("--desfazer", next((self.d / "s").glob("retrato-*.jsonl")))
        self.assertEqual(self.pais(*todos), antes)

    def test_volta_respeita_quem_mudou_depois(self):
        self.corrige("--aplicar")
        self.c.execute("update public.companies set singular_id = %s where id = %s", (self.sem_central, self.pa1))
        self.assertIn("mantidas (alguém mudou depois): 1", self.roda("--desfazer", next((self.d / "s").glob("retrato-*.jsonl"))))
        self.assertEqual(self.pais(self.pa1)[0][0], self.sem_central)

    def test_nao_publica_aviso(self):
        n = "select count(*) from public.evento_publicacao_falha"
        antes = self.c.execute(n).fetchone()[0]
        self.assertGreater(antes, 0, "o contador precisa enxergar aviso publicado")
        self.corrige("--aplicar")
        self.assertEqual(self.c.execute(n).fetchone()[0], antes)


if __name__ == "__main__":
    unittest.main()
