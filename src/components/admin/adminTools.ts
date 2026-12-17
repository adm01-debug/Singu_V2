import { Plug, Activity, AlertTriangle, Map, Mail, Mic, Sparkles, Key, FileText, Shield, ShieldCheck, BookOpen, ScrollText, Share2, Database, ToggleLeft, Gauge, Brain, MessageSquareCheck, LayoutGrid } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';

export type AdminTool = { title: string; description: string; icon: LucideIcon; to: string };

/**
 * Ferramentas do painel administrativo (/admin). Junto com `adminSection` de
 * `src/components/layout/navegacao.ts`, precisa cobrir toda rota sob o guard <Admin>.
 */
export const ADMIN_TOOLS: readonly AdminTool[] = [
  { title: 'Conexões', description: 'Supabase externos, Bitrix24, n8n, MCP Claude e webhooks', icon: Plug, to: '/admin/conexoes' },
  { title: 'Telemetria de Queries', description: 'Monitor de performance do banco externo', icon: Activity, to: '/admin/telemetria' },
  { title: 'Schema Drift Monitor', description: 'Detectar inconsistências de schema', icon: AlertTriangle, to: '/admin/schema-drift' },
  { title: 'Field Mapping Docs', description: 'Documentação de mapeamento campo-a-campo', icon: Map, to: '/admin/field-mapping' },
  { title: 'Email Pipeline', description: 'Saúde da pipeline de email', icon: Mail, to: '/admin/email-diagnostics' },
  { title: 'Voice AI Diagnostics', description: 'Diagnóstico do agente de voz', icon: Mic, to: '/admin/voice-diagnostics' },
  { title: 'Lux Intelligence', description: 'Configuração de webhooks n8n', icon: Sparkles, to: '/admin/lux-config' },
  { title: 'Secrets Management', description: 'Rotação e gestão de secrets', icon: Key, to: '/admin/secrets-management' },
  { title: 'Audit Trail', description: 'Visualizador de trilha de auditoria', icon: FileText, to: '/admin/audit-trail' },
  { title: 'Papéis e Permissões', description: 'Atribuir e revogar papéis de acesso', icon: Shield, to: '/admin/roles' },
  { title: 'Catálogo de Permissões', description: 'Permissões do sistema por módulo, como a matriz RBAC as enxerga', icon: ShieldCheck, to: '/admin/permissions' },
  { title: 'Knowledge Export', description: 'Exportar conhecimento para handoff', icon: BookOpen, to: '/admin/knowledge-export' },
  { title: 'Logs de conexões', description: 'Chamadas, erros e anomalias das integrações', icon: ScrollText, to: '/admin/conexoes/logs' },
  { title: 'Barramento de eventos', description: 'Fila, destinos e reprocessamento da malha de eventos', icon: Share2, to: '/admin/barramento' },
  { title: 'Catálogo de RPCs', description: 'Funções do banco expostas ao sistema, com argumentos e permissão', icon: Database, to: '/admin/catalogo-rpc' },
  { title: 'Feature flags', description: 'Ligar e desligar funcionalidades sem deploy', icon: ToggleLeft, to: '/admin/feature-flags' },
  { title: 'Error budget', description: 'Consumo do orçamento de erro e SLO', icon: Gauge, to: '/admin/error-budget' },
  { title: 'Fila de perfis comportamentais', description: 'Auditoria do reprocessamento de perfis', icon: Brain, to: '/admin/behavioral-regen-audit' },
  { title: 'Feedback de insights', description: 'O que os vendedores marcaram como útil ou errado', icon: MessageSquareCheck, to: '/admin/insight-feedback' },
  { title: 'Documentação interna', description: 'Runbooks, ADRs e contratos do sistema', icon: FileText, to: '/admin/docs' },
  { title: 'Galeria de componentes', description: 'Componentes do design system em uso', icon: LayoutGrid, to: '/admin/component-gallery' },
];
