import { useState } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { BrowserRouter, Link, Route, Routes, useLocation, useNavigate } from 'react-router-dom';
import { useUnsavedChangesGuard } from './useUnsavedChangesGuard';
import { useModalHistory } from './useModalHistory';
import appProviders from '@/app/AppProviders.tsx?raw';

const MENSAGEM = 'Você tem alterações não salvas. Deseja realmente sair?';

function Formulario() {
  const [sujo, setSujo] = useState(false);
  const [modal, setModal] = useState(false);
  const navigate = useNavigate();
  useUnsavedChangesGuard(sujo);
  useModalHistory(modal, () => setModal(false), 'teste');
  return (
    <>
      <h1>Formulário</h1>
      <button onClick={() => setSujo(true)}>editar</button>
      <button onClick={() => setSujo(false)}>salvar</button>
      <button onClick={() => navigate('/outra')}>menu</button>
      <button onClick={() => navigate('?aba=2', { replace: true })}>aba</button>
      <button onClick={() => setModal(true)}>abrir modal</button>
      <button onClick={() => setModal(false)}>fechar modal</button>
    </>
  );
}

function SegundoGuarda() {
  useUnsavedChangesGuard(true);
  return null;
}

function Local() {
  const location = useLocation();
  return <output>{location.pathname + location.search}</output>;
}

function montar(extra?: JSX.Element) {
  return render(
    <BrowserRouter>
      <Link to="/outra">link</Link>
      <Local />
      {extra}
      <Routes>
        <Route path="/form" element={<Formulario />} />
        <Route path="*" element={<h1>Outra página</h1>} />
      </Routes>
    </BrowserRouter>,
  );
}

const clicar = (nome: string) => fireEvent.click(screen.getByText(nome));
const rotaAtual = () => screen.getByRole('status').textContent;
const esperarPopstate = () => act(() => new Promise<void>(resolve => setTimeout(resolve, 50)));

describe('useUnsavedChangesGuard na navegação interna', () => {
  let confirmar: ReturnType<typeof vi.fn>;

  beforeEach(() => {
    window.history.replaceState({ idx: 0 }, '', '/inicio');
    window.history.pushState({ idx: 1 }, '', '/form');
    confirmar = vi.fn().mockReturnValue(false);
    vi.stubGlobal('confirm', confirmar);
  });

  afterEach(() => vi.unstubAllGlobals());

  // O Chrome respeita a ordem de registro e o jsdom não: sem isto o teste de "voltar"
  // passaria mesmo com o listener registrado depois do roteador.
  it('escuta o popstate já na carga do módulo, antes de qualquer roteador', async () => {
    const registrar = vi.spyOn(window, 'addEventListener');
    vi.resetModules();
    await import('./useUnsavedChangesGuard');
    expect(registrar).toHaveBeenCalledWith('popstate', expect.any(Function), true);
    registrar.mockRestore();
  });

  // Os formulários são carregados sob demanda, depois do roteador: sem este import
  // direto o listener acima chegaria tarde e o "voltar" perderia o formulário.
  it('o app importa o módulo do guarda junto com o BrowserRouter', () => {
    expect(appProviders).toMatch(/^import '@\/hooks\/useUnsavedChangesGuard';$/m);
  });

  it('sem alteração, navega sem perguntar', () => {
    montar();
    clicar('link');
    expect(rotaAtual()).toBe('/outra');
    expect(confirmar).not.toHaveBeenCalled();
  });

  it.each(['link', 'menu'])('com alteração, "%s" pergunta e respeita a resposta', nome => {
    montar();
    clicar('editar');

    clicar(nome);
    expect(confirmar).toHaveBeenCalledWith(MENSAGEM);
    expect(rotaAtual()).toBe('/form');

    confirmar.mockReturnValue(true);
    clicar(nome);
    expect(rotaAtual()).toBe('/outra');
  });

  it('depois de salvar, para de perguntar', () => {
    montar();
    clicar('editar');
    clicar('salvar');
    clicar('menu');
    expect(rotaAtual()).toBe('/outra');
    expect(confirmar).not.toHaveBeenCalled();
  });

  it('não pergunta ao mudar só a busca nem ao abrir e fechar modal', async () => {
    montar();
    clicar('editar');
    clicar('aba');
    clicar('abrir modal');
    clicar('fechar modal');
    await esperarPopstate();
    expect(rotaAtual()).toBe('/form?aba=2');
    expect(confirmar).not.toHaveBeenCalled();
  });

  it('voltar do navegador: cancelar mantém a página; confirmar sai', async () => {
    montar();
    clicar('editar');

    window.history.back();
    await waitFor(() => expect(confirmar).toHaveBeenCalledTimes(1));
    await esperarPopstate();
    expect(window.location.pathname).toBe('/form');
    expect(rotaAtual()).toBe('/form');

    confirmar.mockReturnValue(true);
    window.history.back();
    await waitFor(() => expect(rotaAtual()).toBe('/inicio'));
    expect(confirmar).toHaveBeenCalledTimes(2);
  });

  it('dois formulários sujos perguntam uma vez só', () => {
    montar(<SegundoGuarda />);
    clicar('editar');
    confirmar.mockReturnValue(true);
    clicar('menu');
    expect(rotaAtual()).toBe('/outra');
    expect(confirmar).toHaveBeenCalledTimes(1);
  });
});
