/**
 * Monta o `config` enviado ao banco a partir dos campos do formulario de conexoes.
 * - Campos sensiveis voltam do banco mascarados como '***' (o segredo real fica em
 *   encrypted_config): em edicao, campo em branco reenvia '***' para o trigger
 *   preservar o segredo anterior em vez de sobrescreve-lo.
 * - `allowed_tools` e editado como CSV na tela e gravado como array JSON.
 */
export const SENSITIVE_CONNECTION_KEYS: ReadonlySet<string> = new Set([
  'token',
  'api_key',
  'apiKey',
  'secret',
  'password',
  'service_role_key',
  'webhook_secret',
  'database_url',
  'auth_header',
]);

export function initialConnectionFieldValue(raw: unknown): string {
  if (Array.isArray(raw)) return raw.map(String).join(', ');
  if (raw === '***') return '';
  return raw == null ? '' : String(raw);
}

export function buildConnectionConfigPayload(
  fieldKeys: string[],
  values: Record<string, string>,
  existingConfig?: Record<string, unknown> | null,
): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  for (const key of fieldKeys) {
    const raw = (values[key] ?? '').trim();
    if (SENSITIVE_CONNECTION_KEYS.has(key)) {
      if (raw === '') {
        if (existingConfig?.[key] === '***') out[key] = '***';
        continue;
      }
      out[key] = raw;
      continue;
    }
    if (key === 'allowed_tools') {
      const tools = raw.split(',').map(t => t.trim()).filter(Boolean);
      if (tools.length > 0) out[key] = tools;
      continue;
    }
    if (raw !== '') out[key] = raw;
  }
  return out;
}
