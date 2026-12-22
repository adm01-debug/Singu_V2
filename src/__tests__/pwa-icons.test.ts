// FRON-038: os ícones do PWA estavam gravados como texto base64 em arquivos .png,
// então o app instalado e as notificações push ficavam sem ícone.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

const RAIZ = join(__dirname, '..', '..', 'public');
const ASSINATURA_PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

function lerDimensoes(buf: Buffer): { largura: number; altura: number } {
  return { largura: buf.readUInt32BE(16), altura: buf.readUInt32BE(20) };
}

describe('ícones do PWA', () => {
  it.each([
    ['pwa-192x192.png', 192],
    ['pwa-512x512.png', 512],
    ['apple-touch-icon.png', 180],
  ])('%s é um PNG real de %ipx', (arquivo, tamanho) => {
    const buf = readFileSync(join(RAIZ, arquivo));
    expect(buf.subarray(0, 8).equals(ASSINATURA_PNG)).toBe(true);
    expect(lerDimensoes(buf)).toEqual({ largura: tamanho, altura: tamanho });
  });
});
