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
     // Piso de não-regressão (B/R11 B/F01..B/F18). Medido em 2026-12-04 na main:
     // statements 57,07 / branches 48,53 / functions 48,01 / lines 61,33.
     // Margem de 1 ponto porque a cobertura oscila (47,99-48,54) conforme a
     // ordem dos arquivos. Sobe sempre que a cobertura real subir; nunca desce.
     coverage: {
       provider: 'v8',
       reporter: ['text', 'text-summary'],
       thresholds: {
         statements: 57,
         branches: 48,
         functions: 48,
         lines: 61,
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