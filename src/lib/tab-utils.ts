import { logger } from "@/lib/logger";

/**
 * Type-safe tab utilities for Radix UI Tabs
 */

/**
 * Creates a type-safe tab change handler
 * This avoids the need for 'as any' type casts in tab components
 */
export function createTabHandler<T extends string>(
  setter: (value: T) => void,
  validValues?: readonly T[]
): (value: string) => void {
  return (value: string) => {
    if (validValues && !validValues.includes(value as T)) {
      logger.warn(`Invalid tab value: ${value}`);
      return;
    }
    setter(value as T);
  };
}

/**
 * Period filter type for analytics
 */
export type PeriodFilter = '7d' | '30d' | '90d' | '365d' | 'all';
