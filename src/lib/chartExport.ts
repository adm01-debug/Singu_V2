/**
 * Exporta o grafico (Recharts/qualquer SVG) contido no container como PNG.
 * Serializa o <svg> atual — o arquivo sai com os mesmos filtros/dados da tela.
 */
export function exportSvgContainerAsPng(container: HTMLElement | null, filename: string, scale = 2): Promise<boolean> {
  if (typeof document === 'undefined' || !container) return Promise.resolve(false);
  const svg = container.querySelector('svg');
  if (!svg) return Promise.resolve(false);

  const rect = svg.getBoundingClientRect();
  const width = Math.max(Math.round(rect.width || svg.clientWidth || 0), 1);
  const height = Math.max(Math.round(rect.height || svg.clientHeight || 0), 1);

  const clone = svg.cloneNode(true) as SVGSVGElement;
  clone.setAttribute('xmlns', 'http://www.w3.org/2000/svg');
  clone.setAttribute('width', String(width));
  clone.setAttribute('height', String(height));
  if (!clone.getAttribute('viewBox')) clone.setAttribute('viewBox', `0 0 ${width} ${height}`);

  // Fundo branco: PNG transparente fica ilegivel ao colar em relatorio
  const bg = document.createElementNS('http://www.w3.org/2000/svg', 'rect');
  bg.setAttribute('width', '100%');
  bg.setAttribute('height', '100%');
  bg.setAttribute('fill', '#ffffff');
  clone.insertBefore(bg, clone.firstChild);

  const source = new XMLSerializer().serializeToString(clone);
  const dataUrl = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(source)}`;

  return new Promise<boolean>((resolve) => {
    const img = new Image();
    img.onload = () => {
      try {
        const canvas = document.createElement('canvas');
        canvas.width = width * scale;
        canvas.height = height * scale;
        const ctx = canvas.getContext('2d');
        if (!ctx) { resolve(false); return; }
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(0, 0, canvas.width, canvas.height);
        ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
        const a = document.createElement('a');
        a.href = canvas.toDataURL('image/png');
        a.download = `${filename}.png`;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        resolve(true);
      } catch {
        resolve(false);
      }
    };
    img.onerror = () => resolve(false);
    img.src = dataUrl;
  });
}

export function slugifyFilename(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[^\w\s-]/g, '')
    .trim()
    .replace(/\s+/g, '-')
    .toLowerCase() || 'grafico';
}