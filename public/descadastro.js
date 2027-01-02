// Confirmação de descadastro das campanhas. O id vem no fragmento (#), que não vai ao servidor
// e não atrapalha o cache do service worker.
var endpoint = 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/sequence-track';
var alvo = location.hash.slice(1);
var mensagem = document.getElementById('mensagem');
var formulario = document.getElementById('formulario');

if (alvo === 'ok') {
  mensagem.textContent = 'Pronto. Você não receberá mais as nossas campanhas por e-mail.';
} else if (/^[0-9a-f-]{36}$/i.test(alvo)) {
  mensagem.textContent = 'Deseja parar de receber as nossas campanhas por e-mail?';
  formulario.action = endpoint + '?a=unsubscribe&origem=pagina&t=' + alvo;
  formulario.hidden = false;
} else {
  mensagem.textContent = 'Não foi possível descadastrar por este link. Tente novamente ou peça o descadastro ao seu contato na empresa.';
}
window.addEventListener('hashchange', function () { location.reload(); });
