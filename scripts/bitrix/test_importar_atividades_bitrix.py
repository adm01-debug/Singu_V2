import datetime as dt
import unittest

import atividades_bitrix_mapa as m


class TipoDirecao(unittest.TestCase):
    def test_provedor_manda_sobre_type_id(self):
        self.assertEqual(m.tipo_canal({"TYPE_ID": "6", "PROVIDER_ID": "VOXIMPLANT_CALL"}), ("call", "telefone"))
        self.assertEqual(m.tipo_canal({"TYPE_ID": "4", "PROVIDER_ID": "CRM_EMAIL"}), ("email", "email"))
        self.assertEqual(m.tipo_canal({"TYPE_ID": "6", "PROVIDER_ID": "IMOPENLINES_SESSION"}), ("whatsapp", "bitrix_chat"))
        self.assertEqual(m.tipo_canal({"TYPE_ID": "6", "PROVIDER_ID": "CRM_TODO"}), ("note", "tarefa"))

    def test_type_id_sem_provedor_conhecido_e_padrao(self):
        self.assertEqual(m.tipo_canal({"TYPE_ID": "1", "PROVIDER_ID": "X"}), ("meeting", "reuniao_presencial"))
        self.assertEqual(m.tipo_canal({"TYPE_ID": "6", "PROVIDER_ID": "REST_APP"}), ("note", "bitrix"))
        self.assertEqual(m.tipo_canal({}), ("note", "bitrix"))

    def test_type_sempre_no_check_do_banco(self):
        aceitos = {"whatsapp", "call", "email", "meeting", "note", "social", "system", "commercial", "sdr_alert"}
        for t, _ in [*m.POR_TIPO.values(), *m.POR_PROVEDOR.values(), m.PADRAO]:
            self.assertIn(t, aceitos)

    def test_direcao(self):
        self.assertEqual(m.direcao({"DIRECTION": "1"}), ("inbound", "them"))
        self.assertEqual(m.direcao({"DIRECTION": "2"}), ("outbound", "us"))
        self.assertEqual(m.direcao({"DIRECTION": "0"}), ("outbound", "us"))
        self.assertEqual(m.direcao({}), ("outbound", "us"))


class Datas(unittest.TestCase):
    def test_start_time_com_fuso_e_fallback_created(self):
        d = m.data_interacao({"START_TIME": "2021-07-05T19:09:53+03:00"})
        self.assertEqual(d.astimezone(dt.timezone.utc).isoformat(), "2021-07-05T16:09:53+00:00")
        self.assertEqual(m.data_interacao({"START_TIME": "", "CREATED": "2022-01-01T10:00:00+03:00"}).year, 2022)
        self.assertIsNone(m.data_interacao({"START_TIME": "lixo"}))

    def test_duracao_so_de_ligacao_e_plausivel(self):
        atv = {"START_TIME": "2021-07-05T19:09:53+03:00", "END_TIME": "2021-07-05T19:10:18+03:00"}
        self.assertEqual(m.duracao_segundos(atv, "call"), 25)
        self.assertIsNone(m.duracao_segundos(atv, "email"))
        self.assertIsNone(m.duracao_segundos({**atv, "END_TIME": atv["START_TIME"]}, "call"))
        self.assertIsNone(m.duracao_segundos({**atv, "END_TIME": "2021-07-07T19:10:18+03:00"}, "call"))


class Texto(unittest.TestCase):
    def test_html_vira_texto_com_quebras(self):
        h = "<html><head><style>p{x:1}</style></head><body><p>Olá&nbsp;Maria,</p><div>Segue <b>proposta</b>.<br>Abs</div><script>x()</script></body></html>"
        self.assertEqual(m.texto_simples(h, "3"), "Olá Maria,\n\nSegue proposta.\nAbs")

    def test_bbcode(self):
        b = "[b]Pedido[/b] confirmado [url=https://x.com/a]https://x.com/a[/url] e [url=https://y.com]site[/url] &amp; fim"
        self.assertEqual(m.texto_simples(b, "2"), "Pedido confirmado https://x.com/a e site (https://y.com) & fim")

    def test_texto_puro_e_vazio(self):
        self.assertEqual(m.texto_simples("  linha 1 \r\n\r\n\r\n\r\nlinha 2  ", "1"), "linha 1\n\nlinha 2")
        self.assertEqual(m.texto_simples(None, "3"), "")
        self.assertEqual(m.texto_simples("a<br>b", "1"), "a\nb")


class Vinculo(unittest.TestCase):
    CONTATO = {10: ("c-10", "e-da-c10"), 11: ("c-11", None)}
    EMPRESA = {20: "e-20"}
    LEADS = {500: {"CONTACT_ID": "11", "COMPANY_ID": "20"}, 501: {"CONTACT_ID": None, "COMPANY_ID": None}}

    def v(self, atv):
        return m.vincular(atv, self.LEADS, {}, self.CONTATO, self.EMPRESA)

    def test_contato_herda_empresa_dele(self):
        self.assertEqual(self.v({"OWNER_TYPE_ID": "3", "OWNER_ID": "10"}),
                         ("c-10", "e-da-c10", "contato+empresa (herdada do contato)"))

    def test_empresa_direta(self):
        self.assertEqual(self.v({"OWNER_TYPE_ID": "4", "OWNER_ID": "20"}), (None, "e-20", "só empresa"))

    def test_lead_convertido_usa_contato_e_empresa_do_lead(self):
        self.assertEqual(self.v({"OWNER_TYPE_ID": "1", "OWNER_ID": "500"}), ("c-11", "e-20", "contato+empresa"))

    def test_lead_sem_conversao_cai_nas_comunicacoes(self):
        atv = {"OWNER_TYPE_ID": "1", "OWNER_ID": "501",
               "COMMUNICATIONS": [{"ENTITY_TYPE_ID": "3", "ENTITY_ID": "11", "TYPE": "PHONE", "VALUE": "+55..."}]}
        self.assertEqual(self.v(atv), ("c-11", None, "só contato"))

    def test_orfas(self):
        self.assertEqual(self.v({"OWNER_TYPE_ID": "3", "OWNER_ID": "999"})[2],
                         "órfã: contato/empresa do Bitrix não existe no Singu")
        self.assertEqual(self.v({"OWNER_TYPE_ID": "1", "OWNER_ID": "501"})[2], "órfã: sem contato nem empresa no Bitrix")

    def test_comunicacoes_nao_levam_o_valor(self):
        c = m.comunicacoes({"COMMUNICATIONS": [{"ENTITY_TYPE_ID": "3", "ENTITY_ID": "11", "TYPE": "EMAIL", "VALUE": "a@b.c"}]})
        self.assertEqual(c, [{"entidade": "contato", "id": 11, "canal": "EMAIL"}])


class Anexos(unittest.TestCase):
    def test_so_referencia_sem_url(self):
        a = m.anexos({"FILES": [{"id": 1581692, "url": "https://x/crm_show_file.php?fileId=1581692&_efd=segredo"}],
                      "WEBDAV_ELEMENTS": [{"id": "77"}]})
        self.assertEqual(a, [{"fonte": "bitrix24", "bitrix_file_id": 1581692, "tipo": "crm_file"},
                             {"fonte": "bitrix24", "bitrix_disk_id": 77, "tipo": "disk"}])
        self.assertNotIn("segredo", str(a))

    def test_assunto_padrao_e_limite(self):
        self.assertEqual(m.assunto({"SUBJECT": ""}, "call"), "Ligação")
        self.assertEqual(len(m.assunto({"SUBJECT": "x" * 400}, "note")), 255)


if __name__ == "__main__":
    unittest.main()
