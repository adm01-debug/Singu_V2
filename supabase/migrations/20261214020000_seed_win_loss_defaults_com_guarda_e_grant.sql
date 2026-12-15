-- Botao "Configurar motivos padrao" em /win-loss/setup (ReasonsEditor -> useSeedReasons,
-- src/hooks/useWinLoss.ts:236) falha com 42501: EXECUTE foi revogado de authenticated
-- em 20260723103825 e nunca reconcedido. Estado em producao: win_loss_reasons com 0
-- linhas, /win-loss sem catalogo de motivos e o usuario obrigado a digitar os 18.
--
-- A funcao e SECURITY DEFINER e recebia _user_id sem conferir contra auth.uid(): com o
-- grant ela escreveria motivos na conta de qualquer usuario. A guarda abaixo e o que
-- autoriza o grant.
CREATE OR REPLACE FUNCTION public.seed_win_loss_defaults(_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF _user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'seed_win_loss_defaults: _user_id precisa ser o usuario autenticado'
      USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.win_loss_reasons (user_id, category, label, outcome_type, sort_order) VALUES
    -- WON
    (_user_id, 'product', 'Melhor adequação técnica', 'won', 1),
    (_user_id, 'relationship', 'Relacionamento forte com decisor', 'won', 2),
    (_user_id, 'price', 'Melhor proposta comercial', 'won', 3),
    (_user_id, 'timing', 'Timing perfeito', 'won', 4),
    (_user_id, 'product', 'Diferencial competitivo claro', 'won', 5),
    (_user_id, 'relationship', 'Confiança no time de vendas', 'won', 6),
    -- LOST
    (_user_id, 'price', 'Preço acima do orçamento', 'lost', 10),
    (_user_id, 'competition', 'Concorrente escolhido', 'lost', 11),
    (_user_id, 'product', 'Faltou funcionalidade crítica', 'lost', 12),
    (_user_id, 'timing', 'Timing ruim / projeto adiado', 'lost', 13),
    (_user_id, 'budget', 'Sem budget aprovado', 'lost', 14),
    (_user_id, 'authority', 'Não falou com decisor real', 'lost', 15),
    (_user_id, 'need', 'Necessidade não confirmada', 'lost', 16),
    (_user_id, 'relationship', 'Relacionamento fraco', 'lost', 17),
    -- BOTH
    (_user_id, 'other', 'Indicação de cliente atual', 'both', 20),
    (_user_id, 'other', 'Inbound qualificado', 'both', 21),
    (_user_id, 'competition', 'Status quo / não fez nada', 'both', 22),
    (_user_id, 'other', 'Outro', 'both', 99)
  ON CONFLICT (user_id, category, label) DO NOTHING;
END;
$function$;

REVOKE ALL ON FUNCTION public.seed_win_loss_defaults(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.seed_win_loss_defaults(uuid) TO authenticated;
