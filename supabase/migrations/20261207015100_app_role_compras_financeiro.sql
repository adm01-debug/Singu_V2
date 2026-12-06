-- RB-015 (chave PIX do fornecedor, DD-43 / DD-120): papéis "Compras" e "Financeiro".
--
-- Dupla checagem da troca de chave (REGRAS-PAGAMENTO A10; DEC-19 proposta): o Compras, que mantém o
-- contato com o fornecedor, cadastra a chave e registra a videochamada gravada; o Financeiro confere e
-- valida. Quem cadastra ou registra a gravação não valida (checado na migration 20261207015300).
--
-- ADD VALUE fica sozinho nesta migration: valor novo de enum não pode ser usado na mesma transação em que
-- foi criado; a migration seguinte compara o papel como texto (role::text), nunca como literal do enum.

ALTER TYPE public.app_role ADD VALUE IF NOT EXISTS 'compras';
ALTER TYPE public.app_role ADD VALUE IF NOT EXISTS 'financeiro';

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- Postgres não remove valor de enum. Para desfazer: tirar o papel de quem o tem
--   DELETE FROM public.user_roles WHERE role::text IN ('compras', 'financeiro');
-- e deixar os valores sem uso.
