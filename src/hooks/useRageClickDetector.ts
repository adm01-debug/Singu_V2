import { useEffect, useRef } from 'react';
import { logger } from '@/lib/logger';
import { registrarSinalUx, seletorEstavel } from '@/lib/uxSignals';

/** Janela em que a ausência de nova interação caracteriza frustração não resolvida. */
export const JANELA_CONCLUSAO_MS = 3000;

/**
 * Detecta "rage clicks" (vários cliques rápidos na mesma área) — sinal clássico de
 * frustração ou de UI que não responde — e registra se a ação **concluiu**: se o usuário
 * não interage de novo durante `JANELA_CONCLUSAO_MS`, é porque algo mudou na tela;
 * se ele insiste, a frustração continua e a ação não resolveu nada.
 */
export function useRageClickDetector() {
  const clickHistory = useRef<{ timestamp: number; x: number; y: number }[]>([]);
  const pendente = useRef<{ seletor: string; clique: number } | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const RAGE_THRESHOLD = 5; // clicks
  const TIME_WINDOW = 1000; // ms
  const DISTANCE_THRESHOLD = 50; // pixels

  useEffect(() => {
    const concluir = (concluiu: boolean) => {
      if (!pendente.current) return;
      const { seletor, clique } = pendente.current;
      pendente.current = null;
      if (timer.current) {
        clearTimeout(timer.current);
        timer.current = null;
      }
      void registrarSinalUx('rage_click', {
        seletor,
        cliques: clique,
        concluiu,
        janela_ms: JANELA_CONCLUSAO_MS,
      });
    };

    const handleClick = (e: MouseEvent) => {
      const now = Date.now();
      const newClick = { timestamp: now, x: e.clientX, y: e.clientY };

      // Filter old clicks
      clickHistory.current = clickHistory.current.filter(
        click => now - click.timestamp < TIME_WINDOW
      );

      clickHistory.current.push(newClick);

      if (clickHistory.current.length >= RAGE_THRESHOLD) {
        const firstClick = clickHistory.current[0];
        const isSameArea = clickHistory.current.every(
          click =>
            Math.abs(click.x - firstClick.x) < DISTANCE_THRESHOLD &&
            Math.abs(click.y - firstClick.y) < DISTANCE_THRESHOLD
        );

        if (isSameArea) {
          const seletor = seletorEstavel(e.target as Element | null) ?? 'desconhecido';
          logger.warn('[UX Audit] Detectado "Rage Click" em:', {
            seletor,
            cliques: clickHistory.current.length,
            path: window.location.pathname
          });
          clickHistory.current = [];

          const anterior = pendente.current;
          if (timer.current) clearTimeout(timer.current);
          pendente.current = { seletor, clique: (anterior?.clique ?? 0) + 1 };
          timer.current = setTimeout(() => concluir(true), JANELA_CONCLUSAO_MS);
        } else {
          // Interagiu em outro lugar logo após o rage click: a ação anterior não resolveu.
          concluir(false);
        }
      } else {
        concluir(false);
      }
    };

    window.addEventListener('click', handleClick);
    return () => {
      window.removeEventListener('click', handleClick);
      if (timer.current) clearTimeout(timer.current);
      if (pendente.current) concluir(false);
    };
  }, []);
}
