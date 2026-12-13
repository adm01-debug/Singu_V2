import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { EducationCard } from './EducationCard';
import { ProfessionalHistoryCard } from './ProfessionalHistoryCard';
import { SensitivePersonalDataCard } from './SensitivePersonalDataCard';
import type { ContactEducation, ContactProfessionalHistory, ContactSensitivePersonalData } from '@/hooks/useContactPersonalData';

afterEach(cleanup);

const education: ContactEducation = {
  id: 'edu-1',
  contact_id: 'contato-1',
  user_id: 'usuario-1',
  level: 'graduacao',
  course: 'Administracao',
  institution: 'USP',
  status: 'concluido',
  start_year: 2010,
  end_year: 2014,
  source: 'linkedin',
  source_url: 'https://linkedin.com/in/x',
  source_date: '2026-03-12',
  notes: null,
  created_at: '2026-03-12T00:00:00Z',
  updated_at: '2026-03-12T00:00:00Z',
};

const job: ContactProfessionalHistory = {
  id: 'job-1',
  contact_id: 'contato-1',
  user_id: 'usuario-1',
  company_name: 'Promo Brindes',
  role_title: 'Comprador',
  area: 'Compras',
  start_date: '2020-01-01',
  end_date: null,
  is_current: true,
  description: null,
  source: 'manual',
  source_url: null,
  source_date: null,
  created_at: '2026-03-12T00:00:00Z',
  updated_at: '2026-03-12T00:00:00Z',
};

const sensitive: ContactSensitivePersonalData = {
  contact_id: 'contato-1',
  user_id: 'usuario-1',
  religiao: 'Catolica',
  religiao_consentimento_em: '2026-03-12T10:00:00Z',
  religiao_consentimento_forma: 'verbal',
  religiao_consentimento_evidencia: 'e-mail de 12/03/2026',
  religiao_origem: 'vendedor',
  rg_numero: null,
  rg_orgao_emissor: null,
  rg_uf: null,
  cnh_numero: null,
  cnh_categoria: null,
  cnh_validade: null,
  documentos_consentimento_em: null,
  documentos_consentimento_forma: null,
  documentos_consentimento_evidencia: null,
  saude_alergias: [],
  saude_restricoes_alimentares: [],
  saude_observacoes: null,
  saude_consentimento_em: null,
  saude_consentimento_forma: null,
  saude_consentimento_evidencia: null,
  observacoes: null,
  created_at: '2026-03-12T00:00:00Z',
  updated_at: '2026-03-12T00:00:00Z',
};

describe('PersonalDataCards', () => {
  it('mostra a formacao com a fonte do dado e permite remover', () => {
    const onDelete = vi.fn();
    render(
      <EducationCard education={[education]} onAdd={vi.fn()} onUpdate={vi.fn()} onDelete={onDelete} />,
    );

    expect(screen.getByText('Administracao')).toBeTruthy();
    expect(screen.getByText(/LinkedIn/)).toBeTruthy();

    fireEvent.click(screen.getByLabelText('Remover Administracao'));
    expect(onDelete).toHaveBeenCalledWith('edu-1');
  });

  it('marca a experiencia atual sem exigir data de fim', () => {
    render(
      <ProfessionalHistoryCard history={[job]} onAdd={vi.fn()} onUpdate={vi.fn()} onDelete={vi.fn()} />,
    );

    expect(screen.getByText('Promo Brindes')).toBeTruthy();
    expect(screen.getByText('Atual')).toBeTruthy();
    expect(screen.getByText(/atual/)).toBeTruthy();
  });

  it('mostra a religiao com forma e data do consentimento', () => {
    render(<SensitivePersonalDataCard data={sensitive} onSave={vi.fn()} onClear={vi.fn()} />);

    expect(screen.getByText('Catolica')).toBeTruthy();
    expect(screen.getByText(/Consentimento Verbal/)).toBeTruthy();
    expect(screen.getByText(/Evidencia: e-mail de 12\/03\/2026/)).toBeTruthy();
  });

  it('avisa quando a religiao veio do Bitrix sem consentimento', () => {
    render(
      <SensitivePersonalDataCard
        data={{
          ...sensitive,
          religiao_consentimento_em: null,
          religiao_consentimento_forma: null,
          religiao_consentimento_evidencia: null,
          religiao_origem: 'bitrix_sem_consentimento',
        }}
        onSave={vi.fn()}
        onClear={vi.fn()}
      />,
    );

    expect(screen.getByRole('alert').textContent).toMatch(/Veio do Bitrix sem consentimento registrado/);
    expect(screen.queryByText(/Consentimento Verbal/)).toBeNull();
  });

  it('nao permite salvar religiao sem consentimento do titular', () => {
    const onSave = vi.fn();
    render(<SensitivePersonalDataCard data={null} onSave={onSave} onClear={vi.fn()} />);

    fireEvent.click(screen.getByText('Informar'));
    fireEvent.change(screen.getByPlaceholderText('Catolica, evangelica, espirita...'), {
      target: { value: 'Espirita' },
    });

    const salvar = screen.getByRole('button', { name: 'Salvar' }) as HTMLButtonElement;
    expect(salvar.disabled).toBe(true);

    fireEvent.click(salvar);
    expect(onSave).not.toHaveBeenCalled();
  });
});