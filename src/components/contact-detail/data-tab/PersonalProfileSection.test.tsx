import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { cleanup, fireEvent, render, renderHook, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import type { Contact } from '@/hooks/useContactDetail';

const mocks = vi.hoisted(() => ({
  usuario: { id: 'dono-1' },
  sensivel: vi.fn(),
  upsert: vi.fn(),
  update: vi.fn(),
  filtros: vi.fn(),
  toastErro: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: mocks.usuario }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: mocks.toastErro } }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => {
      const consulta = {
        select: () => consulta,
        order: () => consulta,
        eq: (coluna: string, valor: unknown) => { mocks.filtros(tabela, coluna, valor); return consulta; },
        maybeSingle: () => mocks.sensivel(),
        then: (ok: (v: unknown) => unknown) => Promise.resolve({ data: [], error: null }).then(ok),
        upsert: (dados: unknown, opcoes: unknown) => mocks.upsert(tabela, dados, opcoes),
        update: (dados: unknown) => ({
          eq: (coluna: string, valor: unknown) => ({ select: () => mocks.update(tabela, dados, coluna, valor) }),
        }),
      };
      return consulta;
    },
  },
}));

import { usePersonalDataMutations } from '@/hooks/useContactPersonalData';
import { PersonalProfileSection } from './PersonalProfileSection';

const TABELA = 'contact_sensitive_personal_data';

const contato = (extra: Record<string, unknown> = {}) => ({
  id: 'contato-1', user_id: 'dono-1', time_futebol: null, signo: null, naturalidade_cidade: null,
  naturalidade_uf: null, tem_filhos: null, pets: [], bebidas_preferidas: [], presente_preferencia: null,
  presentes_recebidos: [], ...extra,
}) as unknown as Contact;

function Provedor({ children }: { children: ReactNode }) {
  const cliente = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={cliente}>{children}</QueryClientProvider>;
}

const montar = (contact = contato(), onSaveProfile = vi.fn().mockResolvedValue({ id: 'contato-1' })) => {
  render(<PersonalProfileSection contact={contact} onSaveProfile={onSaveProfile} />, { wrapper: Provedor });
  return onSaveProfile;
};

const escrever = (rotulo: string | RegExp, valor: string) =>
  fireEvent.change(screen.getByLabelText(rotulo), { target: { value: valor } });

const escolher = (rotulo: string, opcao: string) => {
  fireEvent.keyDown(screen.getByRole('combobox', { name: rotulo }), { key: 'Enter' });
  fireEvent.keyDown(screen.getByRole('option', { name: opcao }), { key: 'Enter' });
};

const botaoSalvar = () => screen.getByRole('button', { name: 'Salvar' });

beforeAll(() => {
  Element.prototype.scrollIntoView = vi.fn();
  Element.prototype.hasPointerCapture = vi.fn(() => false);
  globalThis.ResizeObserver ??= class { observe() {} unobserve() {} disconnect() {} } as unknown as typeof ResizeObserver;
});

beforeEach(() => {
  vi.clearAllMocks();
  mocks.usuario = { id: 'dono-1' };
  mocks.sensivel.mockResolvedValue({ data: null, error: null });
  mocks.upsert.mockResolvedValue({ error: null });
  mocks.update.mockResolvedValue({ data: [{ contact_id: 'contato-1' }], error: null });
});
afterEach(cleanup);

describe('perfil pessoal (colunas de contacts)', () => {
  it('mostra os campos preenchidos', () => {
    montar(contato({
      time_futebol: 'Santos', signo: 'Leão', naturalidade_cidade: 'Santos', naturalidade_uf: 'SP', tem_filhos: false,
      pets: [{ nome: 'Rex', especie: 'cachorro' }], bebidas_preferidas: ['Café', 'Vinho'],
      presente_preferencia: 'Livros', presentes_recebidos: ['Caneca, 2024'],
    }));
    for (const texto of ['Santos', 'Leão', 'Santos - SP', 'Não', 'Rex (cachorro)', 'Café, Vinho', 'Livros', 'Caneca, 2024']) {
      expect(screen.getByText(texto)).toBeVisible();
    }
  });

  it('grava cada campo na coluna certa', async () => {
    const salvar = montar();
    expect(screen.getByText('Nenhum dado pessoal registrado')).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'Editar perfil pessoal' }));

    escrever('Time de futebol', ' Palmeiras ');
    escolher('Signo', 'Áries');
    escrever('Cidade onde nasceu', 'Campinas');
    escolher('Estado onde nasceu', 'SP');
    escolher('Tem filhos?', 'Sim');
    fireEvent.click(screen.getByRole('button', { name: 'Adicionar pet' }));
    escrever('Nome do pet 1', 'Mia');
    escrever('Espécie do pet 1', 'gato');
    escrever(/Bebidas preferidas/, 'Café\n\nVinho tinto');
    escrever(/O que gosta de ganhar/, 'Livros; evitar chocolate');
    escrever(/Presentes já recebidos/, 'Caneca, 2024');
    fireEvent.click(botaoSalvar());

    await waitFor(() => expect(salvar).toHaveBeenCalledWith({
      time_futebol: 'Palmeiras', signo: 'Áries', naturalidade_cidade: 'Campinas', naturalidade_uf: 'SP',
      tem_filhos: true, pets: [{ nome: 'Mia', especie: 'gato' }], bebidas_preferidas: ['Café', 'Vinho tinto'],
      presente_preferencia: 'Livros; evitar chocolate', presentes_recebidos: ['Caneca, 2024'],
    }));
    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
  }, 20_000); // tres selects do Radix: passa de 5 s em maquina carregada

  it('mantem o formulario aberto quando a gravacao falha', async () => {
    const salvar = montar(contato(), vi.fn().mockResolvedValue(null));
    fireEvent.click(screen.getByRole('button', { name: 'Editar perfil pessoal' }));
    escrever('Time de futebol', 'Bahia');
    fireEvent.click(botaoSalvar());

    await waitFor(() => expect(salvar).toHaveBeenCalled());
    await waitFor(() => expect(botaoSalvar()).toBeEnabled());
    expect(screen.getByLabelText('Time de futebol')).toHaveValue('Bahia');
  });
});

describe('documentos e saude (dados com consentimento)', () => {
  it('nao salva documento sem consentimento e grava as colunas certas com ele', async () => {
    montar();
    fireEvent.click(await screen.findByRole('button', { name: 'Editar Documentos' }));
    escrever('Número do RG', '12.345.678-9');
    escrever('Órgão emissor', 'SSP');
    escrever('Número da CNH', '987');
    escrever('Categoria da CNH', 'ab');
    escrever('Validade da CNH', '2030-05-01');
    expect(botaoSalvar()).toBeDisabled();
    fireEvent.click(botaoSalvar());
    expect(mocks.upsert).not.toHaveBeenCalled();

    fireEvent.click(screen.getByRole('switch'));
    escolher('Forma do consentimento', 'Escrito');
    fireEvent.click(botaoSalvar());

    await waitFor(() => expect(mocks.upsert).toHaveBeenCalledWith(TABELA, {
      contact_id: 'contato-1', user_id: 'dono-1',
      rg_numero: '12.345.678-9', rg_orgao_emissor: 'SSP', rg_uf: null,
      cnh_numero: '987', cnh_categoria: 'AB', cnh_validade: '2030-05-01',
      documentos_consentimento_em: expect.stringMatching(/^\d{4}-\d\d-\d\dT/),
      documentos_consentimento_forma: 'escrito', documentos_consentimento_evidencia: null,
    }, { onConflict: 'contact_id' }));
  });

  it('nao salva saude sem consentimento e grava as colunas certas com ele', async () => {
    montar();
    fireEvent.click(await screen.findByRole('button', { name: 'Editar Saúde e alimentação' }));
    escrever(/Alergias/, 'Amendoim\nCamarão');
    escrever(/Restrições alimentares/, 'Sem glúten');
    expect(botaoSalvar()).toBeDisabled();

    fireEvent.click(screen.getByRole('switch'));
    escrever('Evidência do consentimento', 'ligação de 10/12');
    fireEvent.click(botaoSalvar());

    await waitFor(() => expect(mocks.upsert).toHaveBeenCalledWith(TABELA, {
      contact_id: 'contato-1', user_id: 'dono-1',
      saude_alergias: ['Amendoim', 'Camarão'], saude_restricoes_alimentares: ['Sem glúten'], saude_observacoes: null,
      saude_consentimento_em: expect.any(String), saude_consentimento_forma: 'verbal',
      saude_consentimento_evidencia: 'ligação de 10/12',
    }, { onConflict: 'contact_id' }));
  });

  it('mostra o dado com o consentimento e apaga so o grupo aberto', async () => {
    mocks.sensivel.mockResolvedValue({ error: null, data: {
      rg_numero: '55', cnh_validade: '2030-05-01', documentos_consentimento_em: '2026-12-08T12:00:00Z',
      documentos_consentimento_forma: 'digital', saude_alergias: ['Amendoim'], saude_restricoes_alimentares: [],
      saude_consentimento_em: '2026-12-08T12:00:00Z', saude_consentimento_forma: 'verbal',
    } });
    montar();
    expect(await screen.findByText('55')).toBeVisible();
    expect(screen.getByText('01/05/2030')).toBeVisible();
    expect(screen.getByText('Consentimento Digital em 08/12/2026')).toBeVisible();

    fireEvent.click(screen.getByRole('button', { name: 'Editar Documentos' }));
    fireEvent.click(screen.getByRole('button', { name: 'Apagar dados' }));
    await waitFor(() => expect(mocks.upsert).toHaveBeenCalled());
    const gravado = mocks.upsert.mock.calls[0][1];
    expect(gravado).toMatchObject({ rg_numero: null, cnh_validade: null, documentos_consentimento_em: null });
    expect(Object.keys(gravado).some((coluna) => coluna.startsWith('saude_'))).toBe(false);
  });

  it('gestor ve o dado da carteira de outro vendedor, sem poder editar', async () => {
    mocks.usuario = { id: 'gestor-1' };
    mocks.sensivel.mockResolvedValue({ error: null, data: { rg_numero: '55', user_id: 'dono-1' } });
    montar();
    expect(await screen.findByText('55')).toBeVisible();
    expect(screen.queryByRole('button', { name: /Editar/ })).toBeNull();
    expect(mocks.filtros).not.toHaveBeenCalledWith(TABELA, 'user_id', expect.anything());
  });

  it('erro de leitura avisa, bloqueia a edicao e permite tentar de novo', async () => {
    mocks.sensivel.mockResolvedValueOnce({ data: null, error: { code: '42501', message: 'x' } });
    montar();
    expect(screen.getByLabelText('Carregando documentos')).toBeInTheDocument();
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível carregar documentos e saúde');
    expect(screen.queryByRole('button', { name: 'Editar Documentos' })).toBeNull();

    fireEvent.click(screen.getByRole('button', { name: 'Tentar novamente' }));
    expect(await screen.findByRole('button', { name: 'Editar Documentos' })).toBeVisible();
  });
});

describe('contrato de gravacao do dado sensivel', () => {
  it.each([
    { religiao: 'Católica' },
    { rg_numero: '1' },
    { cnh_numero: '1', documentos_consentimento_em: '2026-12-08T12:00:00Z' },
    { saude_alergias: ['Amendoim'], saude_consentimento_forma: 'verbal' },
  ])('recusa %o sem data e forma do consentimento', async (dados) => {
    const { result } = renderHook(() => usePersonalDataMutations('contato-1'), { wrapper: Provedor });
    await expect(result.current.saveSensitive.mutateAsync(dados)).rejects.toThrow(/consentimento/);
    expect(mocks.upsert).not.toHaveBeenCalled();
  });

  it('apagar a religiao preserva documentos e saude da mesma linha', async () => {
    const { result } = renderHook(() => usePersonalDataMutations('contato-1'), { wrapper: Provedor });
    await result.current.clearSensitive.mutateAsync();
    const [tabela, dados, coluna, valor] = mocks.update.mock.calls[0];
    expect([tabela, coluna, valor]).toEqual([TABELA, 'contact_id', 'contato-1']);
    expect(dados).toMatchObject({ religiao: null, religiao_consentimento_em: null });
    expect(Object.keys(dados).some((c) => /^(rg_|cnh_|documentos_|saude_)/.test(c))).toBe(false);
  });

  it('apagar sem permissao nao finge sucesso', async () => {
    mocks.update.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => usePersonalDataMutations('contato-1'), { wrapper: Provedor });
    await expect(result.current.clearSensitive.mutateAsync()).rejects.toThrow(/dono da carteira/);
  });
});
