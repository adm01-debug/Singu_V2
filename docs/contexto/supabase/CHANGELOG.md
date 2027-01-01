# CHANGELOG do snapshot Supabase

Diff semântico gerado a cada coleta em que algo mudou.

## 2027-01-01 13:13 UTC

- **functions** alterado (11): `public.fn_lead_candidatos(p_email text, p_tel text, p_pendentes boolean)`, `public.fn_lead_exigir_gestor()`, `public.fn_lead_vendedor(p_contato uuid, p_empresa uuid, OUT vendedor uuid, OUT nome text, OUT criterio text, OUT motivo text)`, `public.fn_leads_cuida_da_fila()`, `public.fn_nome_chave(p_nome text)`, `public.fn_pode_ver_reprovadas_ic()`, `public.has_role(_user_id uuid, _role app_role)`, `public.immutable_unaccent(text)`, `public.lead_distribuir(p_lead_id uuid, p_vendedor uuid)`, `public.lead_vendedores()`, `public.whatsapp_phone_key(p_phone text)`

## 2027-01-01 04:15 UTC

- **colunas** adicionado (12): `public.ai_gateway_metrics_2027_02.created_at`, `public.ai_gateway_metrics_2027_02.duration_ms`, `public.ai_gateway_metrics_2027_02.error_code`, `public.ai_gateway_metrics_2027_02.error_message`, `public.ai_gateway_metrics_2027_02.function_name`, `public.ai_gateway_metrics_2027_02.http_status`, `public.ai_gateway_metrics_2027_02.id`, `public.ai_gateway_metrics_2027_02.model`, `public.ai_gateway_metrics_2027_02.status`, `public.ai_gateway_metrics_2027_02.tokens_in`, `public.ai_gateway_metrics_2027_02.tokens_out`, `public.ai_gateway_metrics_2027_02.user_id`
- **constraints** adicionado (3): `public.ai_gateway_metrics_2027_02.ai_gateway_metrics_2027_02_pkey`, `public.ai_gateway_metrics_2027_02.ai_gateway_metrics_duration_ms_check`, `public.ai_gateway_metrics_2027_02.ai_gateway_metrics_status_check`
- **grants** adicionado (1): `public.ai_gateway_metrics_2027_02:service_role`
- **indexes** adicionado (4): `public.ai_gateway_metrics_2027_02_created_at_idx`, `public.ai_gateway_metrics_2027_02_function_name_created_at_idx`, `public.ai_gateway_metrics_2027_02_pkey`, `public.ai_gateway_metrics_2027_02_user_id_created_at_idx`
- **policies (RLS)** adicionado (1): `public.ai_gateway_metrics_2027_02.Service role manages ai_gateway_metrics`
- **tabelas** adicionado (1): `public.ai_gateway_metrics_2027_02`

## 2026-12-31 16:21 UTC

- **colunas** adicionado (54): `public.contato_nao_contatar.contact_id`, `public.contato_nao_contatar.created_at`, `public.contato_nao_contatar.decidido_em`, `public.contato_nao_contatar.decidido_por`, `public.contato_nao_contatar.id`, `public.contato_nao_contatar.origem`, `public.contato_nao_contatar.pedido_em`, `public.contato_nao_contatar.referencia`, `public.contato_nao_contatar.situacao`, `public.lead_entradas.aceita_contato`, `public.lead_entradas.achado_por`, `public.lead_entradas.alerta_parado_em`, `public.lead_entradas.canal`, `public.lead_entradas.captado_em`, `public.lead_entradas.cidade`, `public.lead_entradas.created_at`, `public.lead_entradas.criterio`, `public.lead_entradas.distribuido_em`, `public.lead_entradas.distribuido_por`, `public.lead_entradas.divergencias`, `public.lead_entradas.evento_id`, `public.lead_entradas.lead_captado_id`, `public.lead_entradas.lead_id`, `public.lead_entradas.motivo_fila`, `public.lead_entradas.na_fila_desde`, `public.lead_entradas.origem_sistema`, `public.lead_entradas.prazo_em`, `public.lead_entradas.prazo_estourado_em`, `public.lead_entradas.publicado_em`, `public.lead_entradas.triado_em`, `public.lead_entradas.triado_por`, `public.lead_entradas.triagem`, `public.lead_entradas.uf`, `public.lead_entradas.ultima_acao_em`, `public.lead_entradas.vendedor_nome`, `public.users.dp_colaborador_id`, `public.vw_leads_full.aceita_contato`, `public.vw_leads_full.canal`, `public.vw_leads_full.captado_em`, `public.vw_leads_full.cidade` … (+14)
- **constraints** adicionado (14): `public.contato_nao_contatar.contato_nao_contatar_contact_id_fkey`, `public.contato_nao_contatar.contato_nao_contatar_pedido_unico`, `public.contato_nao_contatar.contato_nao_contatar_pkey`, `public.contato_nao_contatar.contato_nao_contatar_situacao_valida`, `public.lead_entradas.lead_entradas_achado_valido`, `public.lead_entradas.lead_entradas_canal_valido`, `public.lead_entradas.lead_entradas_captado_unico`, `public.lead_entradas.lead_entradas_criterio_valido`, `public.lead_entradas.lead_entradas_fila_tem_motivo`, `public.lead_entradas.lead_entradas_lead_id_fkey`, `public.lead_entradas.lead_entradas_motivo_valido`, `public.lead_entradas.lead_entradas_origem_valida`, `public.lead_entradas.lead_entradas_pkey`, `public.lead_entradas.lead_entradas_triagem_valida`
- **constraints** alterado (1): `public.cadastro_triagem.cadastro_triagem_origem_check`
- **cron jobs** adicionado (1): `5072:singu-leads-prazos`
- **functions** adicionado (20): `public.fn_contato_nao_contatar(p_contact_id uuid)`, `public.fn_contato_nao_contatar_carimbo()`, `public.fn_evento_inbox_aplicar_lead(p_evento evento_inbox)`, `public.fn_lead_acao_do_vendedor()`, `public.fn_lead_avisar(p_lead_id uuid, p_para uuid[], p_titulo text, p_texto text)`, `public.fn_lead_candidatos(p_email text, p_tel text, p_pendentes boolean)`, `public.fn_lead_exigir_gestor()`, `public.fn_lead_publicar(p_lead_id uuid)`, `public.fn_lead_ultima_acao(p_lead_id uuid)`, `public.fn_lead_vendedor(p_contato uuid, p_empresa uuid, OUT vendedor uuid, OUT nome text, OUT criterio text, OUT motivo text)`, `public.fn_lead_voltar_para_fila(p_lead_id uuid, p_motivo text)`, `public.fn_leads_cuida_da_fila()`, `public.fn_leads_gestores()`, `public.fn_leads_guarda_entrada()`, `public.fn_prazo_horas_uteis(p_inicio timestamp with time zone, p_horas numeric)`, `public.lead_contato(p_lead_id uuid)`, `public.lead_distribuir(p_lead_id uuid, p_vendedor uuid)`, `public.lead_triar(p_lead_id uuid, p_destino text, p_motivo text)`, `public.lead_vendedores()`, `public.leads_verificar_prazos()`
- **functions** alterado (8): `public.eventos_publicar(p_tipo text, p_origem text, p_dados jsonb, p_ids jsonb, p_chave_unica text, p_versao integer)`, `public.eventos_tratador_do_sistema(p_evento_id uuid)`, `public.fn_cnpj_chave(p_cnpj text)`, `public.fn_empresa_reprovada_ic(p_company_id uuid)`, `public.fn_evento_inbox_reprocessar(p_limite integer)`, `public.fn_nome_chave(p_nome text)`, `public.has_role(_user_id uuid, _role app_role)`, `public.whatsapp_phone_key(p_phone text)`
- **grants** adicionado (4): `public.contato_nao_contatar:authenticated`, `public.contato_nao_contatar:service_role`, `public.lead_entradas:authenticated`, `public.lead_entradas:service_role`
- **indexes** adicionado (9): `public.contato_nao_contatar_pedido_unico`, `public.contato_nao_contatar_pkey`, `public.idx_contato_nao_contatar_valendo`, `public.idx_lead_entradas_fila`, `public.idx_lead_entradas_prazo`, `public.idx_leads_contact`, `public.lead_entradas_captado_unico`, `public.lead_entradas_pkey`, `public.uq_users_dp_colaborador`
- **lints** removido (1): `fk_without_index:public.leads.leads_contact_id_fkey`
- **migrations** adicionado (1): `20261231220000_entrada_de_leads`
- **policies (RLS)** adicionado (6): `public.contato_nao_contatar.contato_nao_contatar_decisao`, `public.contato_nao_contatar.contato_nao_contatar_leitura`, `public.contato_nao_contatar.contato_nao_contatar_servico`, `public.lead_entradas.lead_entradas_leitura`, `public.lead_entradas.lead_entradas_servico`, `public.leads.leads_gestor_select`
- **tabelas** adicionado (2): `public.contato_nao_contatar`, `public.lead_entradas`
- **triggers** adicionado (3): `public.contato_nao_contatar.trg_contato_nao_contatar_carimbo`, `public.leads.trg_leads_acao_do_vendedor`, `public.leads.trg_leads_guarda_entrada`
- **views** alterado (1): `public.vw_leads_full`

## 2026-12-31 12:18 UTC

- Snapshot inicial.

