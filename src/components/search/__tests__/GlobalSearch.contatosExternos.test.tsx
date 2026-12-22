// FRON-010: o complemento de contatos da busca global mandava filtro `user_id` para
// `vw_search_contacts`, coluna que a view não tem — o PostgREST devolvia 400, o erro era
// engolido sem rastro e o complemento nunca funcionou em produção.
import fs from "node:fs";
import path from "node:path";
import { describe, it, expect } from "vitest";

const caminho = path.resolve(__dirname, "../GlobalSearch.tsx");
const fonte = fs.readFileSync(caminho, "utf-8");
const chamadaExterna = fonte.slice(fonte.indexOf("table: 'vw_search_contacts'") - 120, fonte.indexOf("table: 'vw_search_contacts'") + 420);

describe("GlobalSearch — complemento de contatos (FRON-010)", () => {
  it("consulta vw_search_contacts sem filtro por coluna inexistente", () => {
    expect(chamadaExterna).toContain("vw_search_contacts");
    expect(chamadaExterna).not.toMatch(/column: 'user_id'/);
  });

  it("registra a falha do complemento em vez de engolir em silêncio", () => {
    const inicio = fonte.indexOf("} catch (error) {", fonte.indexOf("vw_search_contacts"));
    const bloco = fonte.slice(inicio, inicio + 300);
    expect(bloco).toContain("logger.warn");
    expect(bloco).not.toMatch(/\} catch \{ \/\* best-effort \*\/ \}/);
  });
});
