-- Volta de 20270101221000_contratos_que_o_singu_publica.sql. NÃO é migration e nenhuma rotina roda este arquivo.
-- Contrato que deixa de valer se desliga, não se apaga: as linhas ficam, com quando e por quem.
-- Rodar ANTES da volta do kit (a coluna `ativo` é da 0.23.4). `lead.criado` não é deste arquivo e não muda.
begin;
update public.contratos_produzidos
   set ativo = false, ativo_mudou_em = now(), ativo_mudou_por = 'volta 20270101221000'
 where dono = 'Singu_V2' and ativo
   and tipo in ('empresa.criada', 'empresa.atualizada', 'responsavel.alterado', 'contato.criado',
                'contato.atualizado', 'fornecedor.chave_pix.validada', 'fornecedor.chave_pix.bloqueada');
commit;
