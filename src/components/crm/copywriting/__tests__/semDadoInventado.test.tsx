import { describe, it, expect } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { HelmetProvider } from 'react-helmet-async';
import CopywritingEnterprise from '@/pages/crm/CopywritingEnterprise';
import { CopyAnalyzer } from '../CopyAnalyzer';
import { SalesScriptGenerator } from '../SalesScriptGenerator';

describe('/crm/copywriting', () => {
  it('não anuncia IA, modo enterprise nem histórico de performance', () => {
    render(<HelmetProvider><CopywritingEnterprise /></HelmetProvider>);
    expect(screen.getByRole('tab', { name: /Checklist de copy/ })).toBeInTheDocument();
    expect(screen.getByRole('tab', { name: /Modelos de script/ })).toBeInTheDocument();
    const texto = document.body.textContent ?? '';
    for (const inventado of ['ENTERPRISE', 'IA', 'Histórico de Performance']) {
      expect(texto).not.toContain(inventado);
    }
  });

  it('checklist não mostra emoções fixas nem promete conversão', () => {
    render(<CopyAnalyzer />);
    fireEvent.change(screen.getByPlaceholderText('Digite ou cole sua copy aqui...'), {
      target: { value: 'Garantido para você agora, exclusivo!' },
    });
    const texto = document.body.textContent ?? '';
    expect(texto).toContain('Pontuação do checklist');
    expect(texto).not.toContain('Alta Conversão');
    expect(texto).not.toContain('FOMO');
  });

  it('monta o script na hora, só com os ajustes aplicados', () => {
    render(<SalesScriptGenerator />);
    fireEvent.click(screen.getByRole('button', { name: /Montar script/ }));
    const texto = document.body.textContent ?? '';
    expect(texto).toContain('direto ao ponto');
    expect(texto).not.toContain('Carnegie: Ativo');
    expect(texto).not.toContain('Gatilho: Reciprocidade');
  });
});
