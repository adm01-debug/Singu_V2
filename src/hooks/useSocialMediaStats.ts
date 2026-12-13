import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';

export interface SocialMediaStatsRow {
  entidade: string;
  total_registros: number;
  com_linkedin: number;
  com_instagram: number;
  com_facebook: number;
  com_x: number;
  pct_com_alguma_rede: number;
}

export function useSocialMediaStats() {
  return useQuery({
    queryKey: ['social-media-stats'],
    queryFn: async (): Promise<SocialMediaStatsRow[]> => {
      const { data, error } = await queryExternalData<SocialMediaStatsRow>({
        table: 'vw_social_media_stats',
        select: '*',
        auditAccess: false,
      });
      if (error) throw error;
      return data ?? [];
    },
    staleTime: 5 * 60 * 1000,
  });
}
