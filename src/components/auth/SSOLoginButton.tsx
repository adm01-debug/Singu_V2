import { useState } from 'react';
import { Building2, Loader2 } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';
import { dominioDoEmail } from '@/lib/sso';

interface SSOLoginButtonProps {
  email: string;
}

export function SSOLoginButton({ email }: SSOLoginButtonProps) {
  const [carregando, setCarregando] = useState(false);

  const entrar = async () => {
    const dominio = dominioDoEmail(email);
    if (!dominio) {
      toast.error('Digite seu e-mail corporativo para entrar com SSO');
      return;
    }
    setCarregando(true);
    const { data, error } = await supabase.auth.signInWithSSO({
      domain: dominio,
      options: { redirectTo: `${window.location.origin}/sso/callback` },
    });
    if (error || !data?.url) {
      const msg = parseApiError(error, 'Não há login SSO configurado para este domínio');
      toast.error(msg);
      logger.error('SSO login error:', { error: msg, dominio });
      setCarregando(false);
      return;
    }
    window.location.assign(data.url);
  };

  return (
    <Button type="button" variant="outline" className="w-full" onClick={entrar} disabled={carregando}>
      {carregando ? <Loader2 className="w-5 h-5 mr-2 animate-spin" /> : <Building2 className="w-5 h-5 mr-2" />}
      Entrar com SSO corporativo
    </Button>
  );
}
