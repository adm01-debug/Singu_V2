 import { defineConfig } from 'vitest/config';
 import path from 'path';
 
 export default defineConfig({
   test: {
     globals: true,
     environment: 'jsdom',
     setupFiles: ['./src/test/setup.ts'],
     // Inject Vite env vars for all modules under test (import.meta.env is per-module,
     // so the setup-file override alone does not reach application code).
     env: {
       VITE_SUPABASE_URL: 'https://test.supabase.co',
       VITE_SUPABASE_PUBLISHABLE_KEY: 'test-key',
       VITE_SUPABASE_PROJECT_ID: 'test-project',
     },
     // Playwright e2e specs (tests/ root + tests/e2e + e2e/) import '@playwright/test'
     // and must not run under vitest. Vitest unit/integration tests live in src/ and
     // the tests/{integration,security,stress} subdirectories.
     include: [
       'src/**/*.{test,spec}.{ts,tsx}',
       'tests/integration/**/*.{test,spec}.{ts,tsx}',
       'tests/security/**/*.{test,spec}.{ts,tsx}',
       'tests/stress/**/*.{test,spec}.{ts,tsx}',
     ],
     exclude: ['node_modules', 'dist', '.idea', '.git', '.cache', 'e2e/**', 'tests/e2e/**'],
     // Piso de não-regressão. Medido em 2026-12-26 sobre o src/ inteiro:
     // statements 22,9 / branches 18,51 / functions 17,63 / lines 23,78. Os números
     // anteriores (57/48/48/61) só contavam os arquivos que algum teste importava.
     // Margem de cerca de 1 ponto porque a cobertura oscila conforme a ordem dos
     // arquivos. Sobe sempre que a cobertura real subir; nunca desce.
     coverage: {
       provider: 'v8',
       reporter: ['text', 'text-summary'],
       // Sem `include` o v8 só mede o que algum teste importa: módulo sem teste
       // nenhum ficava fora da conta e o piso nunca o enxergava.
       include: ['src/**/*.{ts,tsx}'],
       exclude: [
         'src/**/*.{test,spec}.{ts,tsx}',
         'src/**/__tests__/**',
         'src/test/**',
         'src/**/*.d.ts',
         'src/integrations/supabase/types.ts',
       ],
       thresholds: {
         statements: 21,
         branches: 17,
         functions: 16,
         lines: 22,
       },
     },
   },
   resolve: {
     alias: [
       { find: '@', replacement: path.resolve(__dirname, './src') },
        // eslint-disable-next-line sonarjs/super-linear-regex -- bounded by npm: prefix + @; input is always a short module specifier
        { find: /^npm:(.*)@(.*)$/, replacement: '$1' }
     ]
   },
 });