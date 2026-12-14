import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { describe, expect, it } from 'vitest';
import { CarnegieQuickAccess } from '../CarnegieQuickAccess';
import type { Contact } from '@/types';

// Linha de `contacts` como a página do contato recebe do banco: o perfil vem em `behavior` (jsonb).
const linhaDoBanco = {
  id: 'c1',
  first_name: 'Ana',
  last_name: 'Silva',
  behavior: { discProfile: 'D' },
} as unknown as Contact;

describe('CarnegieQuickAccess na página do contato', () => {
  it('mostra o perfil DISC lido de behavior e os 5 atalhos', () => {
    render(
      <MemoryRouter>
        <CarnegieQuickAccess contact={linhaDoBanco} />
      </MemoryRouter>,
    );
    expect(screen.getByText('Princípios de Carnegie')).toBeInTheDocument();
    expect(screen.getByText('DISC D')).toBeInTheDocument();
    for (const atalho of ['Calor Humano', 'Causa Nobre', 'Identidade', 'Fala/Escuta', 'Apreciação']) {
      expect(screen.getByText(atalho)).toBeInTheDocument();
    }
    expect(screen.getByRole('link', { name: /Ver Todos/ })).toHaveAttribute('href', '/insights?tab=carnegie');
  });

  it('sem análise ainda, orienta a começar por Calor Humano', () => {
    render(
      <MemoryRouter>
        <CarnegieQuickAccess contact={linhaDoBanco} />
      </MemoryRouter>,
    );
    expect(screen.getByText('Analise um texto em Calor Humano')).toBeInTheDocument();
  });
});
