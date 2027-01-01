import js from "@eslint/js";
import globals from "globals";
import reactHooks from "eslint-plugin-react-hooks";
import reactRefresh from "eslint-plugin-react-refresh";
import tseslint from "typescript-eslint";
import sonarjs from "eslint-plugin-sonarjs";
import { readFileSync } from "node:fs";

const tetoDeLinhas = JSON.parse(
  readFileSync(new URL("./eslint-max-lines-baseline.json", import.meta.url), "utf8"),
);
const arquivosDeTeste = ["**/*.{test,spec}.{ts,tsx}", "**/__tests__/**"];
const semPages = {
  regex: "^(@/|(\\.\\./)+)pages(/|$)",
  message: "components nao importa de pages: mova o que e compartilhado para components.",
};

export default tseslint.config(
  // docs/arquivo guarda copia de codigo que rodou em producao e nao e executada
  // daqui (ver docs/arquivo/functions-prod-only/README.md): lint nela acusaria a
  // qualidade do original, nao a deste repositorio.
  {
    ignores: [
      "coverage",
      "dist",
      "src/integrations/supabase/types.ts",
      "docs/arquivo/**",
      // Copia vendor do modulo promo-tarefas: o `.promo-tarefas.lock` proibe edicao
      // local (scripts/check-promo-tarefas.mjs roda no ci.yml). Lintar aqui acusaria
      // a qualidade do repositorio-fonte, e o conserto tem de chegar por vendor-sync.
      "supabase/functions/_shared/promo-tarefas/**",
    ],
  },
  // PLT-011: antes daqui `files` cobria so ts/tsx, entao os 126 .mjs/.cjs de scripts/,
  // e2e/ e da raiz nao eram analisados — apesar de rodarem no CI e na manutencao.
  // `ignoreRestSiblings` porque `const { a, b, ...resto } = x` e o idioma de OMITIR
  // chaves, nao variavel esquecida; `argsIgnorePattern: "^_"` para argumento de
  // callback que a assinatura exige e o corpo nao usa.
  {
    ...js.configs.recommended,
    files: ["**/*.{mjs,cjs}"],
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: "module",
      globals: { ...globals.node },
    },
    rules: {
      ...js.configs.recommended.rules,
      "no-unused-vars": [
        "error",
        { ignoreRestSiblings: true, argsIgnorePattern: "^_", varsIgnorePattern: "^_" },
      ],
    },
  },
  {
    extends: [js.configs.recommended, ...tseslint.configs.recommended],
    files: ["**/*.{ts,tsx}"],
    languageOptions: {
      ecmaVersion: 2020,
      globals: globals.browser,
    },
    plugins: {
      "react-hooks": reactHooks,
      "react-refresh": reactRefresh,
      sonarjs,
    },
    rules: {
      ...reactHooks.configs.recommended.rules,
      ...sonarjs.configs.recommended.rules,
      "react-refresh/only-export-components": ["warn", { allowConstantExport: true }],
      "@typescript-eslint/no-unused-vars": "off",
      "@typescript-eslint/no-explicit-any": "error",

      // Cognitive complexity: threshold 50 (down from the original 15, which fired on 188 sites).
      // Currently 22 functions exceed 50; tracked as tech-debt to refactor incrementally.
      // Once all 22 are fixed this will be lowered to 25 → 20 → 15.
      "sonarjs/cognitive-complexity": ["warn", 50],

      // Nested ternaries (a ? b ? c : d : e) are a style/readability concern, not a bug.
      // The codebase uses them heavily in JSX (900+ sites). Disabled while we refactor
      // incrementally; re-enable once the backlog of nested-ternary clean-ups is done.
      "sonarjs/no-nested-conditional": "off",

      // Nested functions: legitimate uses exist (closures, event handlers, factory fns).
      // The sonarjs recommended default treats them as errors; we relax to warn so CI
      // surfaces them without blocking merges.
      "sonarjs/no-nested-functions": "warn",

      // TODO tags are expected during active development; treat as warning.
      "sonarjs/todo-tag": "warn",

      // Intrusive-permissions (geolocation) — used intentionally in visit check-ins.
      "sonarjs/no-intrusive-permissions": "warn",
    },
  },
  {
    // Deno integration-test files use Deno.test() which SonarJS doesn't recognise as a
    // test-framework registration, producing false-positive no-empty-test-file errors.
    // This override must appear AFTER the main config block so it wins.
    files: ["supabase/functions/**/*.test.ts"],
    rules: {
      "sonarjs/no-empty-test-file": "off",
    },
  },
  {
    // shadcn/ui files intentionally export cva() variant functions (e.g. buttonVariants,
    // badgeVariants) alongside their React components. These are stable design-system
    // helpers, not random utilities, so co-location is the right pattern here.
    files: ["src/components/ui/**/*.{ts,tsx}"],
    rules: {
      "react-refresh/only-export-components": "off",
    },
  },
  {
    // Context files export both the React Provider component and the corresponding
    // context object / selector hook. Splitting these would break the single-import
    // ergonomics consumers expect (import { useX, XProvider } from '@/contexts/X').
    files: ["src/contexts/**/*.{ts,tsx}"],
    rules: {
      "react-refresh/only-export-components": "off",
    },
  },
  {
    // Rodada 28/10 — Onda B (findings.md item #3):
    // Regras estilísticas do sonarjs geram ruído em testes sem valor de bug real
    // (assertions triviais em fixtures, regex controlados, pseudo-random em seeds).
    // Rebaixamos para warning nos specs, mantendo o sinal para runtime code.
    // `sonarjs/pseudo-random` fica OFF (era "rebaixamos para warning"): o plugin 4.2.3
    // nao sinaliza mais Math.random de UI/animation e as diretivas por linha
    // viravam "Unused eslint-disable" fatal com --max-warnings=0.
    files: [
      "**/*.test.{ts,tsx}",
      "**/*.spec.{ts,tsx}",
      "src/test/**/*.{ts,tsx}",
      "src/**/__tests__/**/*.{ts,tsx}",
      "tests/**/*.{ts,tsx}",
      "e2e/**/*.{ts,tsx}",
    ],
    rules: {
      "sonarjs/prefer-specific-assertions": "off",
      "sonarjs/no-trivial-assertions": "off",
      "sonarjs/super-linear-regex": "warn",
      "sonarjs/pseudo-random": "off",
      "sonarjs/no-hardcoded-passwords": "off",
      "sonarjs/no-hardcoded-credentials": "off",
      "sonarjs/cognitive-complexity": "off",
      "sonarjs/no-skipped-tests": "off",
      "sonarjs/parameterized-tests": "off",
      "sonarjs/no-floating-point-equality": "warn",
      "sonarjs/unused-import": "warn",
    },
  },
  {
    // scripts/migration são ferramentas Deno one-shot de migração/manutenção, fora do
    // runtime da app (src + supabase/functions mantêm o ratchet 0/0 ADR-020 intacto).
    // SonarJS sinaliza padrões intencionais desses scripts: MD5 apenas para checksum de
    // integridade (não criptografia), regex de glob/parse controlados, e templates
    // multi-linha de log CLI. Mesmo racional dos overrides de spec acima: sem valor de
    // bug real no contexto de tooling offline.
    files: ["scripts/migration/**"],
    rules: {
      "sonarjs/hashing": "off",
      "sonarjs/super-linear-regex": "off",
      "sonarjs/no-nested-template-literals": "off",
      "sonarjs/no-unenclosed-multiline-block": "off",
      "sonarjs/no-clear-text-protocols": "off",
      "sonarjs/no-unused-vars": "off",
      "sonarjs/no-dead-store": "off",
      "sonarjs/cognitive-complexity": "off",
    },
  },
  // INFR-145: log das edge functions tem de passar pelo logger estruturado
  // (`_shared/tracing.ts`), que emite JSON com traceId. console.log cru escapava
  // como texto solto no Logflare. `tracing.ts` e a propria implementacao do logger.
  {
    files: ["supabase/functions/**/*.ts"],
    ignores: [
      "supabase/functions/_shared/tracing.ts",
      // console em teste e saida do runner (skip/relatorio), nao log de producao.
      "supabase/functions/**/*_test.ts",
      "supabase/functions/**/*.test.ts",
      "supabase/functions/_shared/edge-test-harness.ts",
    ],
    rules: { "no-console": ["error", { allow: ["warn", "error"] }] },
  },
  // Ratchet do limite de 400 linhas por arquivo (regra do .lovable/memory/index.md,
  // que ate agora nao tinha enforcement). Arquivo NOVO acima de 400 linhas falha o
  // lint; quem ja passava tem em eslint-max-lines-baseline.json o proprio teto (linhas
  // sem brancos e comentarios), que so pode diminuir: nao pode crescer alem dele.
  {
    files: ["**/*.{ts,tsx}"],
    rules: { "max-lines": ["error", { max: 400, skipBlankLines: true, skipComments: true }] },
  },
  ...Object.entries(tetoDeLinhas).map(([arquivo, max]) => ({
    files: [arquivo],
    rules: { "max-lines": ["error", { max, skipBlankLines: true, skipComments: true }] },
  })),
  // Fronteiras entre camadas. Os blocos sao separados porque, no flat config, a
  // mesma regra em um bloco posterior SUBSTITUI as opcoes do anterior (nao soma):
  // por isso o bloco de components/ui repete a restricao de pages.
  {
    // lib/ e a base: pode importar tipos de hooks e componentes, nunca valor.
    files: ["src/lib/**/*.{ts,tsx}"],
    ignores: arquivosDeTeste,
    rules: {
      "@typescript-eslint/no-restricted-imports": [
        "error",
        {
          patterns: [
            {
              regex: "^(@/|(\\.\\./)+)(hooks|components)(/|$)",
              allowTypeImports: true,
              message: "src/lib nao importa de hooks nem de components (somente `import type`).",
            },
          ],
        },
      ],
    },
  },
  {
    files: ["src/components/**/*.{ts,tsx}"],
    ignores: arquivosDeTeste,
    rules: { "@typescript-eslint/no-restricted-imports": ["error", { patterns: [semPages] }] },
  },
  {
    files: ["src/components/ui/**/*.{ts,tsx}"],
    ignores: arquivosDeTeste,
    rules: {
      "@typescript-eslint/no-restricted-imports": [
        "error",
        {
          patterns: [
            semPages,
            {
              regex: "^(@/|(\\.\\./)+)integrations/supabase/client$",
              message: "components/ui e apresentacao: o acesso ao banco fica em um hook.",
            },
          ],
        },
      ],
    },
  },
);
