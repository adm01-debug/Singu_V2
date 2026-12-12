/**
 * JS entregue ao site do cliente. Toda chamada usa requisição simples
 * (`text/plain` via sendBeacon ou fetch `no-cors`): com `content-type:
 * application/json` o navegador dispara preflight OPTIONS, e o `Access-Control-
 * Allow-Origin` do intent-tracker reflete só o domínio do app — o navegador
 * bloqueava o POST e nenhum sinal chegava (intent_signals = 0 em produção).
 */
export function snippetJs(pixelKey: string, endpoint: string): string {
  return `(function(){var P=${JSON.stringify(pixelKey)},E=${JSON.stringify(endpoint)};
function post(p){var b=JSON.stringify(p);try{if(navigator.sendBeacon&&navigator.sendBeacon(E,new Blob([b],{type:"text/plain;charset=UTF-8"})))return}catch(e){}try{fetch(E,{method:"POST",mode:"no-cors",headers:{"content-type":"text/plain;charset=UTF-8"},body:b,keepalive:true})}catch(e){}}
function s(t,m){post({pixel_key:P,signal_type:t,url:location.href,referrer:document.referrer||null,metadata:m||{}})}
window.SinguIntent={track:s,identify:function(email,company){window.__singuId={email:email,company:company}},pageView:function(){var d=window.__singuId||{};post({pixel_key:P,signal_type:"page_view",url:location.href,referrer:document.referrer||null,contact_email:d.email||null,external_company_id:d.company||null})}};
window.SinguIntent.pageView();
document.addEventListener("submit",function(e){if(e.target&&e.target.tagName==="FORM")s("form_submit",{form:e.target.id||e.target.name||""})},true);
if(/pric|plan|valor/i.test(location.pathname))s("pricing_view");})();`;
}
