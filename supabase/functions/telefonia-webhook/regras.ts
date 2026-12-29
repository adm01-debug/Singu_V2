// Regras puras do webhook de telefonia: normalizacao do numero e leitura da duracao.
// Ficam fora do index.ts para o teste de contrato exercitar sem subir a edge.

export function normalizaTelefone(bruto: string): string {
  let d = bruto.replace(/\D/g, "");
  // Celular/fixo brasileiro com DDI: 55 + DDD + numero = 12 ou 13 digitos.
  if (d.startsWith("55") && d.length > 11) d = d.slice(2);
  return d;
}

export function telefoneValido(digitos: string): boolean {
  return digitos.length >= 10;
}

// O PABX manda segundos ou HH:MM:SS dependendo do modelo; aceitamos os dois.
export function paraSegundos(valor: number | string | undefined): number {
  if (valor === undefined) return 0;
  if (typeof valor === "number") return Number.isFinite(valor) && valor > 0 ? Math.round(valor) : 0;
  if (/^\d+$/.test(valor)) return Number(valor);
  const m = valor.match(/^(\d+):(\d{1,2})(?::(\d{1,2}))?$/);
  if (!m) return 0;
  const [, a, b, c] = m;
  return c ? Number(a) * 3600 + Number(b) * 60 + Number(c) : Number(a) * 60 + Number(b);
}
