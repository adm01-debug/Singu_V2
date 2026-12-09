import React, { useState, useEffect } from 'react';
import {
  Brain,
  Eye,
  Target,
  Compass,
  GitBranch,
  Zap,
  Search,
  Rocket,
  Link,
  Save,
  Sparkles,
} from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle, CardDescription } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { RadioGroup, RadioGroupItem } from '@/components/ui/radio-group';
import { MetaprogramRadioGroup } from './salesperson/MetaprogramRadioGroup';
import { Separator } from '@/components/ui/separator';
import { cn } from '@/lib/utils';
import { DISCProfile, DISC_LABELS } from '@/types';
import { VAKType, VAK_LABELS } from '@/types/vak';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from "@/lib/logger";

interface SalespersonNLPProfile {
  vakProfile: VAKType | null;
  discProfile: DISCProfile | null;
  metaprograms: {
    motivationDirection: string | null;
    referenceFrame: string | null;
    workingStyle: string | null;
    chunkSize: string | null;
    actionFilter: string | null;
    comparisonStyle: string | null;
  };
}

export function SalespersonProfileSettings() {
  const { user } = useAuth();
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [profile, setProfile] = useState<SalespersonNLPProfile>({
    vakProfile: null,
    discProfile: null,
    metaprograms: {
      motivationDirection: null,
      referenceFrame: null,
      workingStyle: null,
      chunkSize: null,
      actionFilter: null,
      comparisonStyle: null,
    },
  });

  useEffect(() => {
    if (!user) return;
    const currentUser = user;
    let cancelled = false;

    const fetchProfile = async () => {
      try {
        const { data, error } = await supabase
          .from('profiles')
          .select('nlp_profile')
          .eq('id', currentUser.id)
          .maybeSingle();

        if (cancelled) return;
        if (!error && data?.nlp_profile) {
          setProfile(data.nlp_profile as unknown as SalespersonNLPProfile);
        }
      } catch (err) {
        if (cancelled) return;
        logger.error('Error fetching profile:', err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    fetchProfile();
    return () => { cancelled = true; };
  }, [user]);

  const handleSave = async () => {
    if (!user) return;
    
    setSaving(true);
    try {
      const { error } = await supabase
        .from('profiles')
        .update({ nlp_profile: profile as unknown as import('@/integrations/supabase/types').Json })
        .eq('id', user.id);

      if (error) throw error;

      toast.success('Perfil PNL salvo com sucesso!', {
        description: 'Sua compatibilidade com clientes será calculada automaticamente.',
      });
    } catch {
      toast.error('Erro ao salvar perfil');
    } finally {
      setSaving(false);
    }
  };

  const updateMetaprogram = (key: keyof SalespersonNLPProfile['metaprograms'], value: string) => {
    setProfile((prev) => ({
      ...prev,
      metaprograms: {
        ...prev.metaprograms,
        [key]: value,
      },
    }));
  };

  if (loading) {
    return (
      <Card>
        <CardContent className="pt-6">
          <div className="animate-pulse space-y-4">
            <div className="h-4 bg-muted rounded w-1/3" />
            <div className="h-20 bg-muted rounded" />
            <div className="h-20 bg-muted rounded" />
          </div>
        </CardContent>
      </Card>
    );
  }

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2">
          <Brain className="w-5 h-5 text-primary" />
          Meu Perfil PNL
        </CardTitle>
        <CardDescription>
          Configure seu perfil para calcular compatibilidade com clientes
        </CardDescription>
      </CardHeader>

      <CardContent className="space-y-6">
        {/* VAK Profile */}
        <div className="space-y-3">
          <Label className="text-sm font-medium flex items-center gap-2">
            <Eye className="w-4 h-4 text-secondary" />
            Sistema Representacional (VAK)
          </Label>
          <p className="text-xs text-muted-foreground">
            Como você processa informações naturalmente?
          </p>
          <RadioGroup
            value={profile.vakProfile || ''}
            onValueChange={(value) => setProfile({ ...profile, vakProfile: value as VAKType })}
            className="grid grid-cols-2 gap-3"
          >
            {(['V', 'A', 'K', 'D'] as VAKType[]).map((type) => (
              <Label
                key={type}
                className={cn(
                  'flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition-all',
                  profile.vakProfile === type
                    ? 'border-primary bg-primary/10'
                    : 'border-border hover:border-primary/50'
                )}
              >
                <RadioGroupItem value={type} className="sr-only" />
                <span className="text-2xl">{VAK_LABELS[type].icon}</span>
                <div>
                  <p className="font-medium text-sm">{VAK_LABELS[type].fullName}</p>
                  <p className="text-xs text-muted-foreground">{VAK_LABELS[type].description?.slice(0, 50)}...</p>
                </div>
              </Label>
            ))}
          </RadioGroup>
        </div>

        <Separator />

        {/* DISC Profile */}
        <div className="space-y-3">
          <Label className="text-sm font-medium flex items-center gap-2">
            <Target className="w-4 h-4 text-info" />
            Perfil DISC
          </Label>
          <p className="text-xs text-muted-foreground">
            Qual é seu estilo comportamental dominante?
          </p>
          <RadioGroup
            value={profile.discProfile || ''}
            onValueChange={(value) => setProfile({ ...profile, discProfile: value as DISCProfile })}
            className="grid grid-cols-2 gap-3"
          >
            {(['D', 'I', 'S', 'C'] as const).map((type) => (
              <Label
                key={type}
                className={cn(
                  'flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition-all',
                  profile.discProfile === type
                    ? 'border-primary bg-primary/10'
                    : 'border-border hover:border-primary/50'
                )}
              >
                <RadioGroupItem value={type} className="sr-only" />
                <span className="text-xl font-bold">{type}</span>
                <div>
                  <p className="font-medium text-sm">{DISC_LABELS[type ?? 'D'].name}</p>
                  <p className="text-xs text-muted-foreground">{DISC_LABELS[type ?? 'D'].description?.slice(0, 40)}...</p>
                </div>
              </Label>
            ))}
          </RadioGroup>
        </div>

        <Separator />

        {/* Metaprograms */}
        <div className="space-y-4">
          <Label className="text-sm font-medium flex items-center gap-2">
            <Sparkles className="w-4 h-4 text-success" />
            Metaprogramas
          </Label>
          <p className="text-xs text-muted-foreground">
            Como você naturalmente pensa e se comunica?
          </p>

          <MetaprogramRadioGroup
            icon={<Zap className="w-3 h-3" />}
            label="Direção Motivacional"
            metaprogramKey="motivationDirection"
            value={profile.metaprograms.motivationDirection || null}
            options={['toward', 'away_from', 'balanced']}
            onChange={(v) => updateMetaprogram('motivationDirection', v)}
          />

          <MetaprogramRadioGroup
            icon={<Compass className="w-3 h-3" />}
            label="Quadro de Referência"
            metaprogramKey="referenceFrame"
            value={profile.metaprograms.referenceFrame || null}
            options={['internal', 'external', 'balanced']}
            onChange={(v) => updateMetaprogram('referenceFrame', v)}
          />

          <MetaprogramRadioGroup
            icon={<GitBranch className="w-3 h-3" />}
            label="Estilo de Trabalho"
            metaprogramKey="workingStyle"
            value={profile.metaprograms.workingStyle || null}
            options={['options', 'procedures', 'balanced']}
            onChange={(v) => updateMetaprogram('workingStyle', v)}
          />

          <MetaprogramRadioGroup
            icon={<Search className="w-3 h-3" />}
            label="Tamanho do Chunk"
            metaprogramKey="chunkSize"
            value={profile.metaprograms.chunkSize || null}
            options={['general', 'specific', 'balanced']}
            onChange={(v) => updateMetaprogram('chunkSize', v)}
          />

          <MetaprogramRadioGroup
            icon={<Rocket className="w-3 h-3" />}
            label="Filtro de Ação"
            metaprogramKey="actionFilter"
            value={profile.metaprograms.actionFilter || null}
            options={['proactive', 'reactive', 'balanced']}
            onChange={(v) => updateMetaprogram('actionFilter', v)}
          />

          <MetaprogramRadioGroup
            icon={<Link className="w-3 h-3" />}
            label="Estilo de Comparação"
            metaprogramKey="comparisonStyle"
            value={profile.metaprograms.comparisonStyle || null}
            options={['sameness', 'difference', 'balanced']}
            onChange={(v) => updateMetaprogram('comparisonStyle', v)}
          />
        </div>

        <Separator />

        <Button onClick={handleSave} disabled={saving} className="w-full gap-2">
          <Save className="w-4 h-4" />
          {saving ? 'Salvando...' : 'Salvar Meu Perfil PNL'}
        </Button>
      </CardContent>
    </Card>
  );
}
