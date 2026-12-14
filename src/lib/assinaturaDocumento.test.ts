import { describe, expect, it } from 'vitest';
import { envioConfirmado, linkAssinatura, montarPayloadEnvio } from './assinaturaDocumento';

const entrada = {
  userId: 'usuario-1',
  signatureId: '11111111-1111-4111-8111-111111111111',
  documentId: '22222222-2222-4222-8222-222222222222',
  signatureToken: 'token-abc',
  origem: 'https://singu-v2.vercel.app/',
  signerName: 'Maria Souza',
  signerEmail: 'maria@exemplo.com',
  renderedHtml: '<p>Contrato</p>',
  mergeData: { nome: 'Maria' },
  templateId: '33333333-3333-4333-8333-333333333333',
  expiresAt: '2027-01-13T00:00:00.000Z',
};

describe('Envio de documento para assinatura (VEND-024)', () => {
  it('grava document_id, que é NOT NULL no banco e vinha nulo do cliente', () => {
    const { assinatura } = montarPayloadEnvio(entrada);
    expect(assinatura.document_id).toBe(entrada.documentId);
    expect(assinatura.id).toBe(entrada.signatureId);
    expect(assinatura.signature_token).toBe(entrada.signatureToken);
  });

  it('registra o HTML mesclado em documents antes da assinatura', () => {
    const { documento } = montarPayloadEnvio(entrada);
    expect(documento.id).toBe(entrada.documentId);
    expect(documento.entity_type).toBe('signature');
    expect(documento.entity_id).toBe(entrada.signatureId);
    expect(documento.file_size).toBe(entrada.renderedHtml.length);
    expect(documento.user_id).toBe(entrada.userId);
  });

  it('aponta documento e e-mail para o link público /signature/:token', () => {
    const { documento, link } = montarPayloadEnvio(entrada);
    expect(link).toBe('https://singu-v2.vercel.app/signature/token-abc');
    expect(documento.file_url).toBe(link);
  });

  it('linkAssinatura não duplica barra e aceita origem sem barra', () => {
    expect(linkAssinatura('https://app.exemplo.com/', 't1')).toBe('https://app.exemplo.com/signature/t1');
    expect(linkAssinatura('https://app.exemplo.com', 't1')).toBe('https://app.exemplo.com/signature/t1');
  });

  it('"enviado" só com confirmação do provedor', () => {
    expect(envioConfirmado({ ok: true })).toBe(true);
    expect(envioConfirmado({ ok: false })).toBe(false);
    expect(envioConfirmado(null)).toBe(false);
    expect(envioConfirmado(undefined)).toBe(false);
  });
});
