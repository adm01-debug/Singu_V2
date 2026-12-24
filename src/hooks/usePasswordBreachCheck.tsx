import { useState, useCallback } from 'react';
import { logger } from '@/lib/logger';

async function sha1(text: string): Promise<string> {
  // SHA-1 is mandated by the HaveIBeenPwned range API for k-anonymity (only the
  // first 5 hash chars are sent over the network). It is not used to store or
  // protect secrets, so the weak-hash warning does not apply here.
  // eslint-disable-next-line sonarjs/hashing
  const buffer = await crypto.subtle.digest('SHA-1', new TextEncoder().encode(text));
  return Array.from(new Uint8Array(buffer))
    .map(b => b.toString(16).padStart(2, '0'))
    .join('')
    .toUpperCase();
}

export function usePasswordBreachCheck() {
  const [isChecking, setIsChecking] = useState(false);
  const [breachCount, setBreachCount] = useState<number | null>(null);
  const [isUnavailable, setIsUnavailable] = useState(false);

  // Devolve o número de vazamentos, ou null quando a consulta não pôde ser feita
  // (rede, CSP, timeout). null nunca significa "senha limpa".
  const checkPassword = useCallback(async (password: string): Promise<number | null> => {
    setIsChecking(true);
    setIsUnavailable(false);
    try {
      const hash = await sha1(password);
      const prefix = hash.slice(0, 5);
      const suffix = hash.slice(5);

      const res = await fetch(`https://api.pwnedpasswords.com/range/${prefix}`, {
        signal: AbortSignal.timeout(5000),
      });
      if (!res.ok) { setBreachCount(null); setIsUnavailable(true); return null; }

      const text = await res.text();
      const match = text.split('\n').find(line => line.startsWith(suffix));
      const count = match ? parseInt(match.split(':')[1], 10) : 0;
      setBreachCount(count);
      return count;
    } catch (err) {
      logger.warn('[HIBP] Check failed:', err);
      setBreachCount(null);
      setIsUnavailable(true);
      return null;
    } finally {
      setIsChecking(false);
    }
  }, []);

  const reset = useCallback(() => { setBreachCount(null); setIsUnavailable(false); }, []);

  return { checkPassword, isChecking, breachCount, isBreached: (breachCount ?? 0) > 0, isUnavailable, reset };
}
