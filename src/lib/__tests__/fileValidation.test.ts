import { describe, it, expect } from 'vitest';
import { validateFileUpload, MIME_IMAGEM, MIME_DOCUMENTO } from '../fileValidation';

const PNG = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
const HTML = Array.from('<script>', c => c.charCodeAt(0));

function arquivo(bytes: number[], nome: string, type: string): File {
  return new File([new Uint8Array(bytes)], nome, { type });
}

describe('validateFileUpload', () => {
  it('aceita tipo permitido com magic bytes corretos', async () => {
    const resultado = await validateFileUpload(arquivo(PNG, 'logo.png', 'image/png'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado).toEqual({ valid: true });
  });

  it('recusa tipo fora da allowlist', async () => {
    const resultado = await validateFileUpload(arquivo(HTML, 'phishing.html', 'text/html'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado.valid).toBe(false);
    expect(resultado.error).toContain('text/html');
  });

  it('recusa arquivo sem tipo declarado', async () => {
    const resultado = await validateFileUpload(arquivo(HTML, 'payload', ''), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado.valid).toBe(false);
  });

  it('recusa MIME que mente sobre o conteudo', async () => {
    const resultado = await validateFileUpload(arquivo(HTML, 'fake.png', 'image/png'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado.valid).toBe(false);
    expect(resultado.error).toContain('image/png');
  });

  it('aceita texto puro, que nao tem assinatura binaria', async () => {
    const resultado = await validateFileUpload(arquivo(HTML, 'lista.csv', 'text/csv'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_DOCUMENTO,
    });
    expect(resultado).toEqual({ valid: true });
  });

  it('recusa arquivo acima do limite de tamanho', async () => {
    const grande = new File([new Uint8Array(3 * 1024 * 1024)], 'grande.png', { type: 'image/png' });
    const resultado = await validateFileUpload(grande, { maxSizeMB: 2, allowedMimeTypes: MIME_IMAGEM });
    expect(resultado.valid).toBe(false);
    expect(resultado.error).toContain('2MB');
  });
});
