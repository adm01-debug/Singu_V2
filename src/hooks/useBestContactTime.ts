import { useQuery } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';

// Chaves reais de get_best_contact_time (jsonb): best_hour, best_hour_label,
// best_day, best_day_label, positive_rate (0-100) e recommendation.
// day_of_week/hour_of_day/success_rate sao os apelidos normalizados que as
// telas consomem (BestTimeHint, widget e Próxima ação).
interface BestContactTime {
  best_hour?: number;
  best_hour_label?: string;
  best_day?: number;
  best_day_label?: string;
  positive_rate?: number;
  recommendation?: string;
  day_of_week?: number | null;
  hour_of_day?: number | null;
  success_rate?: number | null;
  [key: string]: unknown;
}

function normalize(raw: BestContactTime | null | undefined): BestContactTime | null {
  if (!raw) return null;
  return {
    ...raw,
    day_of_week: raw.best_day ?? null,
    hour_of_day: raw.best_hour ?? null,
    success_rate: raw.positive_rate ?? null,
  };
}

export function useBestContactTime(contactId: string, enabled = true) {
  return useQuery({
    queryKey: ['best-contact-time', contactId],
    queryFn: async () => {
      const { data, error } = await callExternalRpc<BestContactTime | BestContactTime[]>(
        'get_best_contact_time',
        { p_contact_id: contactId }
      );
      if (error) throw error;
      if (Array.isArray(data)) return normalize(data[0]);
      return normalize(data);
    },
    enabled: enabled && !!contactId,
    staleTime: 10 * 60 * 1000,
  });
}
