import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';
import { useAuth } from '@/hooks/useAuth';

export interface DiscProfileConfig {
  profile_type: string;
  name: string;
  short_description: string;
  detailed_description: string;
  core_drive: string;
  core_fear: string;
  under_pressure: string;
  ideal_environment: string;
  preferred_pace: string;
  decision_making_style: string;
  opening_strategies: string[];
  presentation_tips: string[];
  objection_handling: string[];
  closing_techniques: string[];
  follow_up_approach: string[];
  power_words: string[];
  avoid_words: string[];
}

export function useDiscProfileConfig(profileType?: string) {
  const { user } = useAuth();
  const normalized = profileType?.charAt(0)?.toUpperCase();
  return useQuery({
    queryKey: ['disc-profile-config', normalized],
    enabled: !!user && !!normalized,
    queryFn: async () => {
      const { data, error } = await queryExternalData({
        table: 'disc_profile_config',
        select: '*',
        filters: [{ type: 'eq', column: 'profile_type', value: normalized! }],
        range: { from: 0, to: 0 },
      });
      if (error) throw error;
      return ((data || [])[0] as unknown as DiscProfileConfig | undefined) ?? null;
    },
    staleTime: 60 * 60 * 1000,
  });
}