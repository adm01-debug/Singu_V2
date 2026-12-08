import { describe, it, expect } from 'vitest';
import { exportSvgContainerAsPng, slugifyFilename } from '../chartExport';

describe('chartExport', () => {
  it('slugifyFilename remove acentos, pontuacao e espacos', () => {
    expect(slugifyFilename('Funil de Conversão')).toBe('funil-de-conversao');
    expect(slugifyFilename('Top Clientes (Pareto 80/20)')).toBe('top-clientes-pareto-8020');
  });

  it('slugifyFilename cai no padrao quando nada sobra', () => {
    expect(slugifyFilename('?!')).toBe('grafico');
  });

  it('exportSvgContainerAsPng devolve false sem container ou sem svg', async () => {
    await expect(exportSvgContainerAsPng(null, 'x')).resolves.toBe(false);
    const div = document.createElement('div');
    await expect(exportSvgContainerAsPng(div, 'x')).resolves.toBe(false);
  });
});