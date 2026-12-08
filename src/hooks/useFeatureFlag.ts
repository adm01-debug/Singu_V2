import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useAuth } from "@/hooks/useAuth";
import type { Database } from "@/integrations/supabase/types";

export interface FeatureFlag {
  name: string;
  enabled: boolean;
  description: string | null;
  roles: string[];
}

/**
 * Hook para consumir uma feature flag.
 * Sem `roles` na flag, vale para todos; com `roles`, só para quem tem algum dos papéis (FF-01).
 */
export function useFeatureFlag(name: string) {
  const { user } = useAuth();

  const { data, isLoading } = useQuery({
    queryKey: ["feature-flag", name],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("feature_flags")
        .select("name, enabled, description, roles")
        .eq("name", name)
        .maybeSingle();
      if (error) throw error;
      return (data ?? null) as FeatureFlag | null;
    },
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const roles = data?.roles ?? [];
  const { data: hasAnyRole, isLoading: rolesLoading } = useQuery({
    queryKey: ["feature-flag-roles", name, user?.id, roles],
    queryFn: async () => {
      if (!user) return false;
      const checks = await Promise.all(
        roles.map((role) => supabase.rpc("has_role", { _user_id: user.id, _role: role as Database["public"]["Enums"]["app_role"] })),
      );
      const failed = checks.find((r) => r.error);
      if (failed?.error) throw failed.error;
      return checks.some((r) => !!r.data);
    },
    enabled: !!data?.enabled && !!user && roles.length > 0,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const roleAllowed = roles.length === 0 ? true : !!hasAnyRole;

  return {
    enabled: !!data?.enabled && roleAllowed,
    flag: data,
    isLoading: isLoading || (roles.length > 0 && rolesLoading),
  };
}

/** Lista todas as feature flags (para painel admin). */
export function useFeatureFlags() {
  return useQuery({
    queryKey: ["feature-flags"],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("feature_flags")
        .select("*")
        .order("name")
        .limit(100);
      if (error) throw error;
      return (data ?? []) as FeatureFlag[];
    },
    staleTime: 60 * 1000,
    refetchOnWindowFocus: false,
  });
}
