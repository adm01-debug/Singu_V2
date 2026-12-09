/** Dispara o download de um texto como arquivo no navegador. */
export function baixarArquivo(conteudo: string, nome: string, tipo: string): void {
  if (typeof document === 'undefined') return;
  const url = URL.createObjectURL(new Blob([conteudo], { type: `${tipo};charset=utf-8;` }));
  const a = document.createElement('a');
  a.href = url;
  a.download = nome;
  a.style.display = 'none';
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}
