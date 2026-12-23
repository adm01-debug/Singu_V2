import js from "@eslint/js";
import globals from "globals";
import reactHooks from "eslint-plugin-react-hooks";
import reactRefresh from "eslint-plugin-react-refresh";
import tseslint from "typescript-eslint";
import sonarjs from "eslint-plugin-sonarjs";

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
  // que ate agora nao tinha enforcement). Arquivos que ja passavam do limite ficam
  // congelados no baseline; arquivo NOVO acima de 400 linhas falha o lint.
  {
    files: ["**/*.{ts,tsx}"],
    rules: { "max-lines": ["error", { max: 400, skipBlankLines: true, skipComments: true }] },
  },
  {
    files: ["src/__tests__/design-system-audit.test.ts", "src/__tests__/ui-improvements-verification.test.ts", "src/components/contact-detail/ContactBehavioralTab.tsx", "src/components/contact-detail/ContactInteractionsTab.tsx", "src/components/contact-detail/ContactOverviewTab.tsx", "src/components/contact-detail/LifeEventsTab.tsx", "src/components/contact-detail/data-tab/CadencePreferencesCard.tsx", "src/components/crm/CadenceRulesConfig.tsx", "src/components/crm/RelationshipKPIsDashboard.tsx", "src/components/dashboard/StrategicNextStepsCard.tsx", "src/components/dashboard/YourDaySection.tsx", "src/components/disc/DISCCompatibilityAlerts.tsx", "src/components/ficha-360/DadosPessoaisCard.tsx", "src/components/ficha-360/PassoFeedbackMenu.tsx", "src/components/ficha-360/ProntidaoTrendChart.tsx", "src/components/ficha-360/ResumoConversaIADialog.tsx", "src/components/ficha-360/SimulationModePanel.tsx", "src/components/forms/InteractionForm.tsx", "src/components/intelligence/CrossRefTab.tsx", "src/components/intelligence/Entity360Tab.tsx", "src/components/intelligence/WhyScoreDrawer.tsx", "src/components/interactions/AdvancedSearchBar.tsx", "src/components/interactions/CanaisQuickFilter.tsx", "src/components/interactions/InteracoesPresetsMenu.tsx", "src/components/interactions/__tests__/CanaisQuickFilter.test.tsx", "src/components/interactions/insights/ObjectionExamplesModal.tsx", "src/components/interactions/insights/ObjectionsSpotlight.tsx", "src/components/interactions/insights/SentimentTrendChart.tsx", "src/components/interactions/insights/ThemeExamplesDrawer.tsx", "src/components/navigation/NavigationPatterns.tsx", "src/components/neuromarketing/NeuroABTracker.tsx", "src/components/neuromarketing/PainClaimGainBuilder.tsx", "src/components/nlp/copywriting/CopywritingAnalyzerTab.tsx", "src/components/search/GlobalSearch.tsx", "src/components/search/SearchPresetsMenu.tsx", "src/components/skeletons/PageSpecificSkeletons.tsx", "src/components/triggers/SalespersonProfileSettings.tsx", "src/data/__tests__/carnegieFunctions.test.ts", "src/data/carnegieAppreciation.ts", "src/data/carnegieEagerWant.ts", "src/data/carnegieFaceSaving.ts", "src/data/carnegieIdentityLabels.ts", "src/data/carnegieNobleCauses.ts", "src/data/carnegieProgressCelebration.ts", "src/data/carnegieTalkRatio.ts", "src/data/carnegieVulnerability.ts", "src/data/carnegieWarmth.ts", "src/data/cognitiveBiasesData.ts", "src/data/copywritingData.ts", "src/data/discAdvancedData.ts", "src/data/neuromarketingData.ts", "src/data/nlpAdvancedData.ts", "src/data/persuasionTemplates.ts", "src/data/sleightOfMouth.ts", "src/data/triggerBundles.ts", "src/data/triggerConflictsMatrix.ts", "src/data/triggersAdvancedData.ts", "src/data/triggersAdvancedRelations.ts", "src/data/triggersExtendedData.ts", "src/data/vakTemplates.ts", "src/hooks/useABM.ts", "src/hooks/useAccountChurnPrediction.ts", "src/hooks/useAdvancedTriggers.ts", "src/hooks/useCoalitionDetection.ts", "src/hooks/useCompanies.ts", "src/hooks/useCopywritingAdvanced.ts", "src/hooks/useDISCAnalysis.ts", "src/hooks/useDealRooms.ts", "src/hooks/useFicha360FilterFavorites.ts", "src/hooks/useInteractionsAdvancedFilter.ts", "src/hooks/useKeyboardShortcutsEnhanced.ts", "src/hooks/useNeuromarketing.ts", "src/hooks/useStakeholderAlerts.ts", "src/hooks/useStakeholderAnalysis.ts", "src/hooks/useWinLoss.ts", "src/hooks/voice/__tests__/voice-system-exhaustive.test.ts", "src/integrations/supabase/types.ts", "src/lib/scriptGenerator.ts", "src/pages/AdminKnowledgeExport.tsx", "src/pages/AdminTelemetria.tsx", "src/pages/Analytics.tsx", "src/pages/Carteira.tsx", "src/pages/Clientes.tsx", "src/pages/ContatoDetalhe.tsx", "src/pages/Contatos.tsx", "src/pages/Documentos.tsx", "src/pages/Ficha360.tsx", "src/pages/FunilVendas.tsx", "src/pages/MarketingHub.tsx", "src/pages/NLPAnalytics.tsx", "src/pages/Parceiros.tsx", "src/pages/Pipeline.tsx", "src/pages/QualidadeCadastral.tsx", "src/pages/RelatorioContato.tsx", "src/pages/admin/BehavioralRegenAudit.tsx", "src/pages/admin/InsightFeedbackAnalytics.tsx", "src/pages/interacoes/InteracoesContent.tsx", "src/pages/tarefas/CreateTaskDialog.tsx", "src/test/company-filters-audit.test.ts", "src/test/company-form-exhaustive.test.tsx", "src/test/telemetry/external-data-telemetry.test.ts", "src/test/telemetry/telemetry-data-integrity.test.ts", "src/test/telemetry/telemetry-helpers.test.ts", "src/types/carnegie-extended.ts", "src/types/carnegie.ts", "src/types/copywriting.ts", "src/types/mbti.ts", "src/types/triggers.ts", "total"],
    rules: { "max-lines": "off" },
  },
);
