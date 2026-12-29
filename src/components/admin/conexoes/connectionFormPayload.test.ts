import { describe, expect, it } from 'vitest';
import { buildConnectionConfigPayload, initialConnectionFieldValue } from './connectionFormPayload';

describe('connectionFormPayload', () => {
  it('converte allowed_tools de CSV para array e omite quando vazio', () => {
    expect(buildConnectionConfigPayload(['allowed_tools'], { allowed_tools: 'search_contacts, list_deals,, ' }))
      .toEqual({ allowed_tools: ['search_contacts', 'list_deals'] });
    expect(buildConnectionConfigPayload(['allowed_tools'], { allowed_tools: '  ' })).toEqual({});
  });

  it('campo secreto em branco na edicao reenvia o placeholder para preservar o segredo', () => {
    const payload = buildConnectionConfigPayload(
      ['server_url', 'token', 'allowed_tools'],
      { server_url: 'https://x.supabase.co/functions/v1/mcp-server', token: '', allowed_tools: '' },
      { token: '***' },
    );
    expect(payload).toEqual({
      server_url: 'https://x.supabase.co/functions/v1/mcp-server',
      token: '***',
    });
  });

  it('nao envia placeholder para conexao nova nem sobrescreve com vazio', () => {
    expect(buildConnectionConfigPayload(['token'], { token: '' })).toEqual({});
    expect(buildConnectionConfigPayload(['token'], { token: '' }, { token: 'segredo-antigo' })).toEqual({});
  });

  it('token digitado substitui o segredo salvo', () => {
    expect(buildConnectionConfigPayload(['token'], { token: ' novo-token-123 ' }, { token: '***' }))
      .toEqual({ token: 'novo-token-123' });
  });

  it('campos nao sensiveis vazios sao omitidos e demais sao copiados', () => {
    expect(buildConnectionConfigPayload(
      ['url', 'method', 'auth_header'],
      { url: 'https://api.exemplo.com', method: '', auth_header: '' },
    )).toEqual({ url: 'https://api.exemplo.com' });
  });

  it('carrega valor inicial mascarando segredo e convertendo array em CSV', () => {
    expect(initialConnectionFieldValue('***')).toBe('');
    expect(initialConnectionFieldValue(['search_contacts', 'list_deals'])).toBe('search_contacts, list_deals');
    expect(initialConnectionFieldValue(null)).toBe('');
    expect(initialConnectionFieldValue('https://x')).toBe('https://x');
  });
});
