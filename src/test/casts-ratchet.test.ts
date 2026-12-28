import { describe, expect, it } from 'vitest';
import { readdirSync, readFileSync } from 'node:fs';
import { join, relative, resolve } from 'node:path';
import ts from 'typescript';
import baseline from './casts-ratchet-baseline.json';

// `as never` e `as unknown as X` desligam a checagem de tipos (nome de RPC, formato
// do payload). Os casos que já existiam estão contados por arquivo no baseline, que
// SÓ PODE DIMINUIR: caso novo reprova. Ao remover um, baixe o número no JSON.
const RAIZ = resolve(__dirname, '../..');
const FORA = /(?:^src\/(?:test\/|integrations\/supabase\/types\.ts$))|(?:__tests__\/)|(?:\.(?:test|spec)\.tsx?$)/;

function listar(pasta: string): string[] {
  return readdirSync(pasta, { withFileTypes: true }).flatMap((item) => {
    const caminho = join(pasta, item.name);
    if (item.isDirectory()) return listar(caminho);
    return /\.tsx?$/.test(item.name) ? [caminho] : [];
  });
}

function contar(codigo: string, nome: string): number {
  const fonte = ts.createSourceFile(nome, codigo, ts.ScriptTarget.Latest, true);
  let total = 0;
  const visitar = (no: ts.Node) => {
    if (ts.isAsExpression(no) || ts.isTypeAssertionExpression(no)) {
      let interno: ts.Expression = no.expression;
      while (ts.isParenthesizedExpression(interno)) interno = interno.expression;
      const passaPorUnknown =
        (ts.isAsExpression(interno) || ts.isTypeAssertionExpression(interno)) &&
        interno.type.kind === ts.SyntaxKind.UnknownKeyword;
      if (no.type.kind === ts.SyntaxKind.NeverKeyword || passaPorUnknown) total += 1;
    }
    ts.forEachChild(no, visitar);
  };
  visitar(fonte);
  return total;
}

describe('casts que desligam a tipagem', () => {
  it('conta `as never` e `as unknown as`, sem contar comentário nem texto', () => {
    const exemplo = `
      // x as never
      const texto = 'y as unknown as Z';
      const a = v as never;
      const b = (v as unknown) as string;
      const c = v as unknown;
      const d = v as string;
    `;
    expect(contar(exemplo, 'exemplo.ts')).toBe(2);
  });

  it('não ganha caso novo em nenhum arquivo de src/', () => {
    const aceitos: Record<string, number> = baseline;
    const acima: string[] = [];
    for (const caminho of listar(join(RAIZ, 'src'))) {
      const nome = relative(RAIZ, caminho).replaceAll('\\', '/');
      if (FORA.test(nome)) continue;
      const codigo = readFileSync(caminho, 'utf8');
      // Pré-filtro: só vale a pena montar a árvore de quem tem cara de cast.
      if (!/\bas\s+(?:never|unknown)\b|<never>/.test(codigo)) continue;
      const total = contar(codigo, nome);
      const teto = aceitos[nome] ?? 0;
      if (total > teto) acima.push(`${nome}: ${total} (aceito: ${teto})`);
    }
    expect(acima, 'Troque o cast por um tipo real (src/integrations/supabase/types.ts).').toEqual([]);
  }, 60_000); // lê todo o src/: sob cobertura passa dos 5s padrão
});
