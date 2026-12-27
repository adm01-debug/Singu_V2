import { readFileSync } from 'node:fs';
import path from 'node:path';
import { describe, it, expect } from 'vitest';
import {
  validateFileUpload, motivoRecusaMidia, MIDIA_AUDIO, MIDIA_VIDEO,
  MIME_IMAGEM, MIME_DOCUMENTO, ACCEPT_DOCUMENTO,
  nomeParaArquivo,
} from '../fileValidation';

const PNG = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
const HTML = Array.from('<script>', c => c.charCodeAt(0));
const ZIP = [0x50, 0x4b, 0x03, 0x04, 0x14, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x00];

/** RIFF + tamanho + marca do formato (bytes 8-11): 'WEBP' no webp, 'WAVE' no wav. */
function riff(marca: string): number[] {
  return [
    ...Array.from('RIFF', c => c.charCodeAt(0)),
    0x24, 0x00, 0x00, 0x00,
    ...Array.from(marca, c => c.charCodeAt(0)),
  ];
}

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

  it('aceita webp de verdade (RIFF com marca WEBP)', async () => {
    const resultado = await validateFileUpload(arquivo(riff('WEBP'), 'foto.webp', 'image/webp'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado).toEqual({ valid: true });
  });

  it('recusa wav renomeado para webp (RIFF sozinho nao basta)', async () => {
    const resultado = await validateFileUpload(arquivo(riff('WAVE'), 'audio.webp', 'image/webp'), {
      maxSizeMB: 2,
      allowedMimeTypes: MIME_IMAGEM,
    });
    expect(resultado.valid).toBe(false);
    expect(resultado.error).toContain('image/webp');
  });

  it('aceita zip, que o fluxo de documentos envia', async () => {
    const resultado = await validateFileUpload(arquivo(ZIP, 'pacote.zip', 'application/zip'), {
      maxSizeMB: 50,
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

describe('allowlist de documento', () => {
  it('tem os mesmos MIME que os buckets documents e interaction-attachments', () => {
    const sql = readFileSync(
      path.resolve(__dirname, '../../../supabase/migrations/20261223184000_hardening_buckets_mime.sql'),
      'utf-8',
    );
    const bloco = sql
      .split("WHERE id IN ('contact-avatars', 'company-logos');")[1]
      .split("WHERE id IN ('documents', 'interaction-attachments')")[0];
    const naMigration = [...bloco.matchAll(/'((?:application|text|image)\/[^']+)'/g)].map(m => m[1]);

    expect([...naMigration].sort()).toEqual([...MIME_DOCUMENTO].sort());
  });

  it('expoe a lista pronta para o accept do input de arquivo', () => {
    expect(ACCEPT_DOCUMENTO.split(',')).toEqual([...MIME_DOCUMENTO]);
  });

  it('aceita arquivo legitimo quando o navegador nao informa o tipo', async () => {
    const zip = new File([new Uint8Array([0x50, 0x4b, 0x03, 0x04, 0, 0, 0, 0, 0, 0, 0, 0])], 'anexos.zip');
    expect(zip.type).toBe('');
    await expect(validateFileUpload(zip, { maxSizeMB: 50, allowedMimeTypes: MIME_DOCUMENTO })).resolves.toEqual({ valid: true });
  });

  it('sem tipo e sem extensao conhecida continua recusado', async () => {
    const estranho = new File(['qualquer coisa'], 'anexo.xyz');
    const r = await validateFileUpload(estranho, { maxSizeMB: 50, allowedMimeTypes: MIME_DOCUMENTO });
    expect(r.valid).toBe(false);
  });

  it('extensao nao salva conteudo mentiroso: html renomeado para .png e recusado', async () => {
    const falso = new File(['<script>alert(1)</script>'], 'foto.png');
    const r = await validateFileUpload(falso, { maxSizeMB: 50, allowedMimeTypes: MIME_DOCUMENTO });
    expect(r.valid).toBe(false);
  });
});

describe('motivoRecusaMidia', () => {
  it.each([
    [MIDIA_AUDIO, 'voz.ogg', 'audio/ogg'],
    [MIDIA_AUDIO, 'voz.opus', ''],
    [MIDIA_AUDIO, 'voz.ogg', 'video/ogg'],
    [MIDIA_AUDIO, 'sem-extensao', 'audio/mp4'],
    [MIDIA_VIDEO, 'reuniao.mp4', 'video/mp4'],
    [MIDIA_VIDEO, 'reuniao.MKV', ''],
  ])('aceita mídia legítima %#: %s (%s)', (midia, nome, tipo) => {
    expect(motivoRecusaMidia(arquivo([1], nome, tipo), midia)).toBeNull();
  });

  it.each([
    [MIDIA_AUDIO, 'planilha.xlsx', 'application/vnd.ms-excel'],
    [MIDIA_VIDEO, 'foto.png', 'image/png'],
    [MIDIA_VIDEO, 'audio.mp3', 'audio/mpeg'],
  ])('recusa outra família %#: %s', (midia, nome, tipo) => {
    expect(motivoRecusaMidia(arquivo([1], nome, tipo), midia)).toContain(midia.rotulo);
  });

  it('respeita o teto de tamanho', () => {
    const comTamanho = (bytes: number) => {
      const video = arquivo([1], 'reuniao.mp4', 'video/mp4');
      Object.defineProperty(video, 'size', { value: bytes });
      return motivoRecusaMidia(video, MIDIA_VIDEO);
    };
    expect(comTamanho(500 * 1024 * 1024)).toBeNull();
    expect(comTamanho(500 * 1024 * 1024 + 1)).toBe('Arquivo muito grande (máximo 500MB)');
  });
});

describe('nomeParaArquivo', () => {
  it.each([
    ['orçamento nº 12.pdf', 'orcamento_n_12.pdf'],
    ['Aprovação (final).PNG', 'Aprovacao_final_.PNG'],
    ['contrato-2026_v1.docx', 'contrato-2026_v1.docx'],
  ])('%s vira %s, que o serviço de arquivos aceita', (nome, esperado) => {
    expect(nomeParaArquivo(nome)).toBe(esperado);
  });
});
