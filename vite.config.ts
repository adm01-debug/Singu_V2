import { defineConfig } from "vite";
import react from "@vitejs/plugin-react-swc";
import path from "path";
import { readFileSync } from "fs";
import { VitePWA } from "vite-plugin-pwa";

// https://vitejs.dev/config/
const pkg = JSON.parse(readFileSync(path.resolve(__dirname, "package.json"), "utf-8"));

const SUPABASE_PRODUCAO = "https://pgxfvjmuubtbowutlide.supabase.co";

/**
 * Nos testes de navegador do CI (E2E_BACKEND_DESCARTAVEL=1) a política de segurança troca o Supabase de produção pelo
 * backend descartável desta máquina. Ela continua valendo por inteiro, e a produção fica proibida também no navegador.
 */
function politicaDoAmbiente(texto: string): string {
  if (process.env.E2E_BACKEND_DESCARTAVEL !== "1") return texto;
  const local = new URL(process.env.VITE_SUPABASE_URL ?? "");
  if (!["127.0.0.1", "localhost"].includes(local.hostname)) throw new Error(`backend descartável fora desta máquina: ${local.origin}`);
  return texto
    .replaceAll(SUPABASE_PRODUCAO.replace("https", "wss"), local.origin.replace("http", "ws"))
    .replaceAll(SUPABASE_PRODUCAO, local.origin);
}

export default defineConfig(({ mode }) => ({
  define: {
    __APP_VERSION__: JSON.stringify(pkg.version),
    // Canal de diagnostico para o E2E: o runner exporta VITE_E2E_HOOKS=1 antes
    // de `vite build` (playwright.config webServer) para que o bundle exponha
    // window.__SINGU_E2E__. Sem a variavel o bloco e eliminado por dead-code
    // elimination e nada extra vai para o bundle de producao.
    __E2E_HOOKS__: JSON.stringify(process.env.VITE_E2E_HOOKS === '1'),
  },
  server: {
    host: "::",
    port: 8080,
    hmr: {
      overlay: false,
    },
    headers: {
      "X-Frame-Options": "DENY",
      "X-Content-Type-Options": "nosniff",
      "Referrer-Policy": "strict-origin-when-cross-origin",
      "Permissions-Policy": "camera=(), microphone=(self), geolocation=(self), payment=()",
      "Content-Security-Policy": politicaDoAmbiente("default-src 'self'; script-src 'self' 'sha256-sYJ822lRSbSbdIYbHjVFxkfTvz9XkoRhV95gVFkY4UQ='; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data: blob: https:; connect-src 'self' https://pgxfvjmuubtbowutlide.supabase.co wss://pgxfvjmuubtbowutlide.supabase.co https://api.elevenlabs.io; media-src 'self' blob:; worker-src 'self' blob:; object-src 'none'; base-uri 'self';"),
    },
  },
  plugins: [
    react(),
    { name: "politica-do-ambiente", transformIndexHtml: politicaDoAmbiente },
    mode === "production" &&
      VitePWA({
        registerType: "autoUpdate",
        includeAssets: ["favicon.ico", "apple-touch-icon.png", "mask-icon.svg"],
        manifest: {
          name: "SINGU - CRM Inteligente",
          short_name: "SINGU",
          description: "Sistema de Inteligência Relacional para gestão de contatos e relacionamentos",
          theme_color: "#2563eb",
          background_color: "#f8fafc",
          display: "standalone",
          orientation: "portrait",
          scope: "/",
          start_url: "/",
          icons: [
            {
              src: "/pwa-192x192.png",
              sizes: "192x192",
              type: "image/png",
            },
            {
              src: "/pwa-512x512.png",
              sizes: "512x512",
              type: "image/png",
            },
            {
              src: "/pwa-512x512.png",
              sizes: "512x512",
              type: "image/png",
              purpose: "any maskable",
            },
          ],
        },
        workbox: {
          globPatterns: ["**/*.{js,css,html,ico,png,svg,woff2}"],
          // Push handlers (push / notificationclick / pushsubscriptionchange) live in
          // public/sw-push.js and are imported into the generated SW, so ONE worker owns
          // scope "/". The browser byte-checks imported scripts, so editing sw-push.js
          // still triggers a SW update. It is imported, not precached.
          importScripts: ["sw-push.js"],
          globIgnores: ["sw-push.js"],
          maximumFileSizeToCacheInBytes: 5 * 1024 * 1024,
          // TQ-8: Supabase API responses contain PII (contacts, interactions, etc.).
          // Runtime caching them would persist PII in the browser's Cache Storage
          // even after logout — a privacy risk on shared devices.
          // Static assets are pre-cached above; API calls are always network-only.
          runtimeCaching: [],
        },
      }),
  ].filter(Boolean),
  resolve: {
    alias: {
      "@": path.resolve(__dirname, "./src"),
    },
  },
  build: {
    target: "es2022",
    // Minification with esbuild (faster than terser, built-in)
    minify: "esbuild",
    // Enable CSS minification and code splitting
    cssMinify: true,
    cssCodeSplit: true,
    // Reduce source map size in production
    sourcemap: false,
    // Chunk size warning threshold (kB)
    chunkSizeWarningLimit: 600,
    // Optimize asset inlining — inline assets < 8kB
    assetsInlineLimit: 8192,
    rollupOptions: {
      output: {
        // Compact output format
        compact: true,
        // Hashed filenames for long-term caching
        chunkFileNames: "assets/js/[name]-[hash].js",
        entryFileNames: "assets/js/[name]-[hash].js",
        assetFileNames: "assets/[ext]/[name]-[hash].[ext]",
        manualChunks: {
          // Core vendor — loaded on every page
          "vendor-react": ["react", "react-dom", "react-router-dom"],
          "vendor-query": ["@tanstack/react-query"],
          "vendor-supabase": ["@supabase/supabase-js"],
          // Heavy UI libs — loaded on demand via lazy routes
          "vendor-charts": ["recharts"],
          "vendor-motion": ["framer-motion"],
          // Utilitários de classe usados por toda a UI — fora de vendor-charts
          "vendor-ui": ["clsx", "tailwind-merge"],
          // UI primitives shared across pages
          "vendor-radix": [
            "@radix-ui/react-dialog",
            "@radix-ui/react-popover",
            "@radix-ui/react-tabs",
            "@radix-ui/react-tooltip",
            "@radix-ui/react-select",
            "@radix-ui/react-dropdown-menu",
            "@radix-ui/react-scroll-area",
          ],
          // Form handling
          "vendor-forms": [
            "react-hook-form",
            "@hookform/resolvers",
            "zod",
          ],
          // Date utilities
          "vendor-date": ["date-fns"],
        },
      },
      // Tree-shake more aggressively
      treeshake: {
        moduleSideEffects: "no-external",
        preset: "recommended",
      },
    },
  },
  // Optimize dependency pre-bundling
  optimizeDeps: {
    include: [
      "react",
      "react-dom",
      "react-router-dom",
      "@tanstack/react-query",
      "@supabase/supabase-js",
    ],
  },
}));
