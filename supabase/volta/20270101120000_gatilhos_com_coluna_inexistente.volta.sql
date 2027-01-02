-- Volta de 20270101120000_gatilhos_com_coluna_inexistente.
-- A ida conserta dois problemas que travavam gravacao:
--   1. devolve os tipos aceitos em intent_signals.signal_type (a constricao tinha sido apertada demais);
--   2. derruba o gatilho trg_sync_novelty_to_product, que apontava para a coluna products.is_new -- coluna que
--      NAO existe. Esse gatilho derrubava toda gravacao em product_novelties.
-- A volta devolve o corpo anterior de sequence_event_to_intent_signal e a constricao antiga. O gatilho derrubado
-- NAO volta: ele so funcionaria com uma coluna que nao existe, ou seja, religa-lo reintroduz a falha.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

ALTER TABLE public.intent_signals DROP CONSTRAINT IF EXISTS intent_signals_signal_type_check;
ALTER TABLE public.intent_signals ADD CONSTRAINT intent_signals_signal_type_check CHECK (
  signal_type = ANY (ARRAY['abandono_carrinho','pedido_confirmado','primeira_compra','aniversario','cliente_inativo','reabertura','ticket_alto','cotacao_recebida','pagina_vista','formulario_enviado','visita_site']::text[])
);

COMMIT;
