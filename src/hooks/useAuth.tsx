import { useState, useEffect, createContext, useContext, ReactNode, forwardRef, useCallback, useMemo, useRef } from 'react';
import { User, Session, AuthChangeEvent } from '@supabase/supabase-js';
import { supabase } from '@/integrations/supabase/client';
import { useLocation, useNavigate } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { logger, setLogUser } from "@/lib/logger";
import { useDeviceDetection } from '@/hooks/useDeviceDetection';
import { clearUserContext } from '@/lib/errorReporting';
import { PageLoadingFallback } from '@/components/feedback/PageLoadingFallback';

interface AuthContextType {
  user: User | null;
  session: Session | null;
  loading: boolean;
  signUp: (
    email: string,
    password: string,
    metadata?: { first_name?: string; last_name?: string }
  ) => Promise<{ error: Error | null; needsEmailVerification?: boolean }>;
  signIn: (email: string, password: string) => Promise<{ error: Error | null }>;
  signOut: () => Promise<void>;
  refreshSession: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

// Tempo antes da expiração para refresh automático (5 minutos)
const REFRESH_THRESHOLD_MS = 5 * 60 * 1000;

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(true);
  const refreshTimeoutRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const isHandling401Ref = useRef(false);
  const accessCheckedRef = useRef(false);
  const qc = useQueryClient();

  useEffect(() => {
    setLogUser(user?.id || null);
    return () => setLogUser(null);
  }, [user?.id]);

  // Função para agendar refresh automático
  const scheduleTokenRefresh = useCallback((currentSession: Session | null) => {
    // Limpar timeout anterior
    if (refreshTimeoutRef.current) {
      clearTimeout(refreshTimeoutRef.current);
      refreshTimeoutRef.current = null;
    }

    if (!currentSession?.expires_at) return;

    const expiresAt = currentSession.expires_at * 1000; // Converter para ms
    const now = Date.now();
    const timeUntilExpiry = expiresAt - now;
    const refreshTime = timeUntilExpiry - REFRESH_THRESHOLD_MS;

    if (refreshTime > 0) {
      refreshTimeoutRef.current = setTimeout(async () => {
        if (import.meta.env.DEV) logger.log('🔄 Refreshing session token...');
        try {
          const { data, error } = await supabase.auth.refreshSession();
          if (error) {
            logger.error('Failed to refresh session:', error);
            // Sessão expirou, redirecionar para login
            toast.error('Sua sessão expirou. Por favor, faça login novamente.');
          } else if (data.session) {
            if (import.meta.env.DEV) logger.log('✅ Session refreshed successfully');
            scheduleTokenRefresh(data.session);
          }
        } catch (err) {
          logger.error('Error refreshing session:', err);
        }
      }, refreshTime);
    } else if (timeUntilExpiry <= 0) {
      // Sessão já expirou
      if (import.meta.env.DEV) logger.warn('⚠️ Session already expired');
    }
  }, []);

  // Refresh manual da sessão
  const refreshSession = useCallback(async () => {
    try {
      const { data, error } = await supabase.auth.refreshSession();
      if (error) throw error;
      if (data.session) {
        setSession(data.session);
        setUser(data.session.user);
        scheduleTokenRefresh(data.session);
      }
    } catch (err) {
      logger.error('Error refreshing session:', err);
      toast.error('Erro ao atualizar sessão.');
    }
  }, [scheduleTokenRefresh]);

  // SEGU-063: aqui a validação é só um espelho para o usuário. Toda edge que
  // grava dados chama assertAccessAllowed, então derrubar esta função não
  // libera nada. A falha continua fail-open para não quebrar leitura.
  const enforceAccessPolicy = useCallback(async () => {
    if (accessCheckedRef.current) return;
    accessCheckedRef.current = true;
    try {
      const { data, error } = await supabase.functions.invoke('validate-access', {
        body: { user_agent: navigator.userAgent.slice(0, 512) },
      });
      if (error) {
        logger.warn('validate-access indisponível (fail-open):', error);
        return;
      }
      const result = data as { allowed?: boolean; message?: string } | null;
      if (result?.allowed === false) {
        toast.error(result.message || 'Acesso bloqueado pela política de segurança desta conta.');
        // Fora do callback de auth para não travar o lock do supabase-js.
        setTimeout(() => { void supabase.auth.signOut(); }, 0);
      }
    } catch (err) {
      logger.warn('validate-access falhou (fail-open):', err);
    }
  }, []);

  useEffect(() => {
    // Set up auth state listener
    const { data: { subscription } } = supabase.auth.onAuthStateChange(
      (event: AuthChangeEvent, newSession) => {
        if (import.meta.env.DEV) logger.log('🔐 Auth event:', event);
        
        setSession(newSession);
        setUser(newSession?.user ?? null);
        setLoading(false);

        // Tratar diferentes eventos de auth
        switch (event) {
          case 'SIGNED_IN':
            scheduleTokenRefresh(newSession);
            toast.success('Login realizado com sucesso!');
            void enforceAccessPolicy();
            break;
            
          case 'SIGNED_OUT':
            if (refreshTimeoutRef.current) {
              clearTimeout(refreshTimeoutRef.current);
              refreshTimeoutRef.current = null;
            }
            clearUserContext();
            break;
            
          case 'TOKEN_REFRESHED':
            if (import.meta.env.DEV) logger.log('🔄 Token refreshed via auth event');
            scheduleTokenRefresh(newSession);
            break;
            
          case 'USER_UPDATED':
            toast.success('Perfil atualizado!');
            break;
            
          case 'PASSWORD_RECOVERY':
            toast.info('Siga as instruções para recuperar sua senha.');
            break;
        }
      }
    );

    // Check for existing session — always call setLoading(false) so app never stays stuck
    supabase.auth.getSession()
      .then(({ data: { session: existingSession } }) => {
        setSession(existingSession);
        setUser(existingSession?.user ?? null);
        setLoading(false);
        if (existingSession) {
          scheduleTokenRefresh(existingSession);
          void enforceAccessPolicy();
        }
      })
      .catch((err: unknown) => {
        logger.error('Failed to retrieve session:', err);
        setLoading(false);
      });

    // Cleanup
    return () => {
      subscription.unsubscribe();
      if (refreshTimeoutRef.current) {
        clearTimeout(refreshTimeoutRef.current);
      }
    };
  }, [scheduleTokenRefresh, enforceAccessPolicy]);

  // Interceptar erros 401 globalmente
  useEffect(() => {
    const originalFetch = window.fetch;

    window.fetch = async (...args) => {
      const response = await originalFetch(...args);

      if (response.status !== 401) return response;

      const url = typeof args[0] === 'string' ? args[0] : args[0] instanceof Request ? args[0].url : '';
      const isBackendRequest =
        url.includes('/auth/v1') || url.includes('/rest/v1') || url.includes('/functions/v1') || url.includes('supabase');
      const isRefreshRequest = url.includes('/auth/v1/token');

      if (!isBackendRequest || isRefreshRequest || isHandling401Ref.current) {
        return response;
      }

      logger.warn('⚠️ 401 Unauthorized - attempting session refresh');
      isHandling401Ref.current = true;

      try {
        const { data, error } = await supabase.auth.refreshSession();
        if (error || !data.session) {
          toast.error('Sua sessão expirou. Por favor, faça login novamente.');
          await supabase.auth.signOut();
          setUser(null);
          setSession(null);
        }
      } catch (err) {
        logger.error('Failed to handle 401:', err);
      } finally {
        isHandling401Ref.current = false;
      }

      return response;
    };

    return () => {
      window.fetch = originalFetch;
    };
  }, []);

  const signUp = useCallback(async (
    email: string,
    password: string,
    metadata?: { first_name?: string; last_name?: string }
  ) => {
    try {
      const redirectUrl = `${window.location.origin}/`;

      const { data, error } = await supabase.auth.signUp({
        email,
        password,
        options: {
          emailRedirectTo: redirectUrl,
          data: metadata,
        },
      });

      if (error) {
        if (error.message.includes('already registered')) {
          return { error: new Error('Este email já está cadastrado. Tente fazer login.') };
        }
        return { error };
      }

      return { error: null, needsEmailVerification: !data.session };
    } catch (err) {
      return { error: err as Error };
    }
  }, []);

  const device = useDeviceDetection();

  const signIn = useCallback(async (email: string, password: string) => {
    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email,
        password
      });

      if (error) {
        if (error.message.includes('Invalid login credentials')) {
          return { error: new Error('Email ou senha incorretos.') };
        }
        return { error };
      }

      // Guard pós-migração: se o usuário exige reset, encerra a sessão e
      // dispara o fluxo /reset-password?forced=true.
      const mustReset = Boolean(
        (data?.user?.user_metadata as { must_reset_password?: boolean } | undefined)
          ?.must_reset_password
      );
      if (mustReset) {
        try {
          if (data?.user?.email) {
            await supabase.auth.resetPasswordForEmail(data.user.email, {
              redirectTo: `${window.location.origin}/reset-password?forced=true`,
            });
          }
        } catch (err) {
          logger.warn('resetPasswordForEmail (forced) falhou:', err);
        }
        await supabase.auth.signOut();
        toast.info(
          'Por segurança, sua senha precisa ser redefinida. Enviamos um link para o seu e-mail.'
        );
        return {
          error: new Error(
            'É necessário redefinir sua senha. Verifique seu e-mail para continuar.'
          ),
        };
      }

      // Telemetria de dispositivo: registra login em novo device sem bloquear
      // o acesso (a EF é passiva e devolve apenas is_new/is_trusted).
      void supabase.functions
        .invoke('detect-new-device', {
          body: {
            fingerprint: device.fingerprint,
            device_name: device.deviceName,
            browser: device.browser,
            os: device.os,
          },
        })
        .catch((err) => logger.warn('detect-new-device falhou:', err));

      return { error: null };
    } catch (err) {
      return { error: err as Error };
    }
  }, [device.browser, device.deviceName, device.fingerprint, device.os]);

  const signOut = useCallback(async () => {
    if (refreshTimeoutRef.current) {
      clearTimeout(refreshTimeoutRef.current);
      refreshTimeoutRef.current = null;
    }
    await supabase.auth.signOut();
    qc.clear();
    setUser(null);
    setSession(null);
    toast.success('Logout realizado com sucesso!');
  }, [qc]);

  // AUDC-10: objeto literal a cada render trocava a identidade do contexto e
  // re-renderizava todo consumidor de useAuth. Memoizado por dependencia real.
  const value = useMemo(
    () => ({ user, session, loading, signUp, signIn, signOut, refreshSession }),
    [user, session, loading, signUp, signIn, signOut, refreshSession]
  );

  return (
    <AuthContext.Provider value={value}>
      {children}
    </AuthContext.Provider>
  );
}

const AUTH_FALLBACK: AuthContextType = {
  user: null,
  session: null,
  loading: true,
  signUp: async () => ({ error: new Error('AuthProvider not mounted') }),
  signIn: async () => ({ error: new Error('AuthProvider not mounted') }),
  signOut: async () => {},
  refreshSession: async () => {},
};

// eslint-disable-next-line react-refresh/only-export-components -- `useAuth` consome o AuthContext, criado na linha 26 deste mesmo arquivo; em arquivo separado o hook ficaria longe do contexto que ele le
export function useAuth() {
  const context = useContext(AuthContext);
  if (context === undefined) {
    // During HMR the provider may momentarily unmount; return a safe fallback
    // instead of throwing, which would crash the entire tree.
    if (import.meta.env.DEV) {
      return AUTH_FALLBACK;
    }
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
}

// Protected route wrapper - using forwardRef to avoid ref warnings
interface RequireAuthProps {
  children: ReactNode;
}

export const RequireAuth = forwardRef<HTMLDivElement, RequireAuthProps>(
  function RequireAuth({ children }, ref) {
    const { user, loading } = useAuth();
    const navigate = useNavigate();
    const location = useLocation();

    useEffect(() => {
      if (!loading && !user) {
        const returnTo = `${location.pathname}${location.search}${location.hash}`;
        navigate('/auth', { replace: true, state: { from: returnTo } });
      }
    }, [user, loading, navigate, location.pathname, location.search, location.hash]);

    if (loading) {
      return <div ref={ref}><PageLoadingFallback /></div>;
    }

    if (!user) {
      return null;
    }

    return <>{children}</>;
  }
);

RequireAuth.displayName = 'RequireAuth';
