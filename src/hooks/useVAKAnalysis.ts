import { useState, useCallback } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import {
  VAKType,
  VAKProfile,
  VAKAnalysisResult
} from '@/types/vak';
import { analisarVAK } from '../../supabase/functions/_shared/nlp/perfil-nlp';
import { logger } from "@/lib/logger";

export function useVAKAnalysis() {
  const { user } = useAuth();
  const [analyzing, setAnalyzing] = useState(false);

  // Calculo vive em _shared/nlp/perfil-nlp.ts (mesma fonte usada pela edge
  // nlp-analyzer), para nao existirem duas verdades sobre o mesmo texto.
  const analyzeText = useCallback((text: string): VAKAnalysisResult => analisarVAK(text), []);

  const saveAnalysis = useCallback(async (contactId: string, analysis: VAKAnalysisResult, text: string, interactionId?: string): Promise<boolean> => {
    if (!user) return false;
    try {
      const { error } = await supabase.from('vak_analysis_history').insert({
        user_id: user.id, contact_id: contactId, interaction_id: interactionId || null,
        primary_modality: analysis.dominantSystem, secondary_modality: analysis.secondarySystem,
        confidence: analysis.confidence, analysis_source: 'keyword_match',
        visual_score: Math.round(analysis.visual.score), auditory_score: Math.round(analysis.auditory.score),
        kinesthetic_score: Math.round(analysis.kinesthetic.score), digital_score: Math.round(analysis.digital.score),
        visual_words: analysis.visual.words, auditory_words: analysis.auditory.words,
        kinesthetic_words: analysis.kinesthetic.words, digital_words: analysis.digital.words,
        analyzed_text: text.substring(0, 1000)
      });
      if (error) throw error;
      return true;
    } catch (error) {
      logger.error('Error saving VAK analysis:', error);
      throw error;
    }
  }, [user]);

  const getContactVAKProfile = useCallback(async (contactId: string): Promise<VAKProfile | null> => {
    if (!user) return null;
    try {
      const { data, error } = await supabase.from('vak_analysis_history').select('id, visual_score, auditory_score, kinesthetic_score, digital_score, visual_words, auditory_words, kinesthetic_words, digital_words, created_at').eq('contact_id', contactId).eq('user_id', user.id).order('created_at', { ascending: false })
      .limit(50);
      if (error) throw error;
      if (!data || data.length === 0) return null;
      const history = data;
      const totals = history.reduce((acc, entry) => {
        acc.visual += entry.visual_score; acc.auditory += entry.auditory_score; acc.kinesthetic += entry.kinesthetic_score; acc.digital += entry.digital_score ?? 0; acc.count++;
        acc.totalWords += ((entry.visual_words?.length ?? 0) + (entry.auditory_words?.length ?? 0) + (entry.kinesthetic_words?.length ?? 0) + (entry.digital_words?.length ?? 0));
        return acc;
      }, { visual: 0, auditory: 0, kinesthetic: 0, digital: 0, count: 0, totalWords: 0 });
      const avgScores = { visual: totals.visual / totals.count, auditory: totals.auditory / totals.count, kinesthetic: totals.kinesthetic / totals.count, digital: totals.digital / totals.count };
      const sortedTypes = (Object.entries(avgScores) as [string, number][]).sort((a, b) => b[1] - a[1]);
      const typeMap: Record<string, VAKType> = { visual: 'V', auditory: 'A', kinesthetic: 'K', digital: 'D' };
      return {
        primary: typeMap[sortedTypes[0][0]], secondary: sortedTypes[1][1] > 20 ? typeMap[sortedTypes[1][0]] : null,
        scores: avgScores, confidence: Math.round(Math.min(100, Math.max(0, (totals.count * 15) + ((sortedTypes[0][1] - sortedTypes[1][1]) * 1.5) + (totals.totalWords * 0.5)))),
        lastAnalyzedAt: history[0].created_at, totalWordsAnalyzed: totals.totalWords, historyId: history[0].id,
      };
    } catch (error) {
      logger.error('Error getting VAK profile:', error);
      throw error;
    }
  }, [user]);

  const analyzeContactInteractions = useCallback(async (contactId: string): Promise<VAKProfile | null> => {
    if (!user) return null;
    setAnalyzing(true);
    try {
      const { data: interactions, error } = await supabase.from('interactions').select('id, content, transcription').eq('contact_id', contactId).eq('user_id', user.id)
      .limit(200);
      if (error) throw error;
      if (!interactions) return null;
      await Promise.all(
        interactions
          .filter(i => [i.content, i.transcription].filter(Boolean).join(' ').trim().length > 10)
          .map(i => {
            const text = [i.content, i.transcription].filter(Boolean).join(' ');
            return saveAnalysis(contactId, analyzeText(text), text, i.id);
          })
      );
      return await getContactVAKProfile(contactId);
    } finally {
      setAnalyzing(false);
    }
  }, [user, analyzeText, saveAnalysis, getContactVAKProfile]);

  const clearContactAnalysis = useCallback(async (contactId: string): Promise<boolean> => {
    if (!user) return false;
    try {
      const { error } = await supabase.from('vak_analysis_history').delete().eq('contact_id', contactId).eq('user_id', user.id);
      return !error;
    } catch {
      return false;
    }
  }, [user]);

  return { analyzing, analyzeText, saveAnalysis, getContactVAKProfile, analyzeContactInteractions, clearContactAnalysis };
}
