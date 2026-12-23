# PADRÃO-ALVO — Singu V2

> Fase 3 da auditoria de design. Base: commit `1669325` (o mesmo que está em produção na Vercel em 23/12/2026).
> Critério de decisão: **adotar o que já predomina no código** e mudar só o que fere o piso de qualidade.
> Nada aqui muda estrutura de tela, fluxo, menu ou biblioteca. A cor da marca `#4D96FF` não muda.
> Valores marcados com ⚙ foram calculados por script a partir de `src/index.css`.

## 1. Como os tokens se organizam

Duas camadas, no lugar onde já vivem hoje:

1. **Primitivo**: variável CSS em `src/index.css` (`--primary`, `--space-4`, `--shadow-md`).
2. **Semântico**: classe do Tailwind em `tailwind.config.ts` (`bg-primary`, `text-h1`, `z-modal`). Tela só usa esta camada.

Camada de componente só onde já existe: `src/components/ui/*`.

Trava técnica: as classes de papel de texto (`text-h1`, `text-body`…) já existem em `src/index.css:546-555`, mas o `twMerge` de `src/lib/utils.ts` as confunde com cor e descarta uma das duas quando aparecem juntas. Por isso o registro delas no `twMerge` vem antes de qualquer migração de texto.

---

# PARTE A — REGRA COMUM (reaproveitável nos outros sistemas)

## 2. Escala de texto: 8 papéis de trabalho

Tamanho fixo: não cresce com a largura da tela. Família única de interface: Inter (títulos seguem em Space Grotesk, ver §9).

| Papel (classe) | Tamanho / linha | Peso | Tracking | Usar em |
|---|---|---|---|---|
| `text-small` | 12 / 16 px | 400 | 0 | apoio, data, legenda, rótulo de gráfico, texto de selo |
| `text-body` | 14 / 20 px | 400 | 0 | corpo, célula de tabela, campo no computador, botão |
| `text-lead` | 16 / 24 px | 400 | 0 | mensagem de conversa, campo no celular, vitrine |
| `text-h4` | 14 / 20 px | 600 | 0 | subtítulo dentro de card, rótulo de grupo |
| `text-h3` | 16 / 24 px | 600 | 0 | título de card e de modal |
| `text-h2` | 18 / 24 px | 600 | -0,01em | título de seção |
| `text-h1` | 24 / 32 px | 600 | -0,02em | título de página (um por tela) e número de card largo; no cartão de indicador do kit (`StatCard`) o número usa `text-h2`, para o valor caber inteiro |
| `text-metric` | 30 / 36 px | 600 | -0,02em | número de destaque, no máximo um bloco por tela |

Só em vitrine (login, landing pública, proposta pública, boas-vindas): `text-display` 36 / 44 px, peso 700.

`text-caption` e `text-eyebrow` não são papéis novos: ficam como apelidos de `text-small` com peso 500, só para o componente Typography que já os usa. Tela nova não usa.

Regras:

* Nada abaixo de 12 px, inclusive em gráfico e selo.
* Número em coluna ou em indicador: `tabular-nums`; em tabela, alinhado à direita.
* Maiúsculas só em sigla. Rótulo de seção usa `text-small` com peso 500, sem `uppercase` e sem tracking largo.
* Linha de leitura de 50 a 75 caracteres: `max-w-prose` em parágrafo.
* Altura de linha de título entre 1,33 e 1,5, acima do piso de 1,1 a 1,3. Justificativa: 14/20, 16/24 e 24/32 são os valores que o Tailwind já aplica nesses tamanhos (menor mudança), todos caem na grade de 4 px, e em título de 14 e 16 px uma linha de 1,3 daria 18 e 21 px, fora da grade. Só `text-metric` (30/36 = 1,2) e `text-display` (36/44 = 1,22) ficam no piso.
* Pesos permitidos: 400, 500, 600 e 700 (700 só em vitrine).

## 3. Espaço

Escala: **4 · 8 · 12 · 16 · 24 · 32 · 48 · 64 px** (`1 2 3 4 6 8 12 16`).

Exceção justificada: **2 px e 6 px** (`0.5` e `1.5`) seguem válidos só *dentro* de controle com até 32 px de altura (selo, chip, ícone + texto do botão). Motivo: em peça desse tamanho o degrau de 4 px é grosso demais, e o kit já é construído assim. Fora disso, 6 vira 8 e 2 vira 4.

| Onde | Valor |
|---|---|
| Padding de página | 16 px no celular, 24 px a partir de 768 |
| Largura máxima de página | 1400 px, centralizada, a mesma em todas as telas |
| Entre seções da página | 24 px |
| Entre cards da mesma grade | 16 px |
| Padding de card | 16 px |
| Padding de modal | 24 px |
| Entre campos de formulário | 16 px |
| Rótulo → campo | 8 px |
| Ícone → texto | 8 px (6 px em selo e botão pequeno) |

## 4. Controles

| Tamanho | Altura | Texto | Ícone | Uso |
|---|---|---|---|---|
| `sm` | 32 px | 12 px no botão, 14 px no campo | 16 px | linha de tabela, barra densa, dentro de card |
| `default` | 36 px | 14 px | 16 px | padrão de tela e formulário |
| `lg` | 40 px | 14 px | 20 px | ação final de formulário e de modal, login |

* Campo, seletor e botão na mesma linha têm a mesma altura.
* Botão só de ícone é quadrado com a mesma altura (`icon-sm` 32, `icon` 36).
* Em ponteiro de toque (`pointer: coarse`) todo controle tem ao menos 44×44 px. No computador, alvo mínimo de 24×24 px.
* Altura nunca é sobrescrita na tela (`className="h-7"`): escolhe-se o `size`.
* Hierarquia: `default` (primária, uma por tela) · `outline` (secundária) · `ghost` (terciária) · `destructive` · `link` (ação dentro de texto). As outras 9 saem (E068): `gradient`, `gradient-success`, `gradient-warning`, `premium`, `success`, `warning` e `info` viram `default`; `secondary` e `glass` viram `outline`.

## 5. Forma

* **Raio (4):** 4 px selo, caixa de seleção, tecla (`rounded-sm`) · 8 px controle (`rounded-md`) · 12 px card, modal, menu (`rounded-lg`) · completo para avatar e selo redondo (`rounded-full`).
* **Sombra (3):** nenhuma em card · `shadow-md` em menu e popover · `shadow-lg` em modal e gaveta. `shadow-sm` só no polegar do interruptor.
* **Borda:** 1 px. Decorativa em `border-border`; de controle em `border-input` (≥ 3:1).
* **Camadas:** a escala nomeada que já existe em `tailwind.config.ts`: `z-dropdown` 100 · `z-sticky` 200 · `z-fixed` 300 · `z-overlay` 400 · `z-modal-backdrop` 500 · `z-modal` 600 · `z-popover` 700 · `z-tooltip` 800 · `z-toast` 900. `z-0` e `z-10` só para empilhar dentro do próprio componente.
* **Opacidade de texto:** proibida abaixo de 70 % (⚙ `muted-foreground/60` dá 2,89:1 no claro e 3,83:1 no escuro). Desabilitado = `opacity-50`.

## 6. Movimento

150 ms (hover, foco), 200 ms (abrir e fechar), 250 ms (gaveta, modal). `duration-250` é acrescentada ao `tailwind.config.ts`. Uma curva: `cubic-bezier(0.4, 0, 0.2, 1)`, que já é a padrão do Tailwind. Número não anima ao entrar. `scale` em hover sai. `prefers-reduced-motion` já é respeitado no CSS (`src/index.css:854`) e no framer-motion (`src/app/AppProviders.tsx:55`): mantém.

## 7. Ícones

`lucide-react`, espessura 2. Ao lado de texto: 16 px (`h-4 w-4`); exceção justificada: dentro de selo (Badge), 12 px fixados pelo próprio componente, porque o selo tem 20 px de altura e texto de 12 px; com título de página ou item de menu: 20 px (`h-5 w-5`); solto como ação: 16 a 20 px, teto 24. Estado vazio: 32 px. Emoji não faz papel de ícone.

## 8. Regras por tipo de tela

| Tipo | Regra |
|---|---|
| Lista/tabela | linha de 40 px (32 no modo compacto que já existe), cabeçalho fixo, número à direita, truncar com tooltip, uma paginação (`PaginationBar`), ≥ 8 linhas visíveis em 1366×768, filtros numa linha só acima da tabela |
| Formulário | rótulo sempre visível, obrigatório com `*`, erro abaixo do campo dizendo como corrigir, grade de até 2 colunas, máscara pt-BR |
| Detalhe | nome, status e dado-chave no topo; ações à direita; o resto em blocos |
| Painel | número que exige ação primeiro; cards da fileira com a mesma altura; até 5 indicadores por fileira (6 só quando o conjunto tem exatamente 6: a partir de 1536 px em cartão, ou a partir de 1024 px na faixa compacta de Empresas) |
| Conversa | lista com linha de 56 a 64 px, mensagem 16/24 no celular e 14/20 no computador, campo de resposta fixo embaixo |
| Configuração | cada opção com uma linha de explicação e o estado salvo visível |

Toda busca de dados tem carregando (`Skeleton`), vazio (`EmptyState` com próxima ação) e erro (`ErrorState` com "Tentar de novo"). Toda ação confirma sucesso ou falha por aviso (`sonner`). Ação destrutiva usa `AlertDialog` citando o nome do item.

**Trabalho x vitrine.** Vitrine: `/auth`, `/reset-password`, `/sso/callback`, `/survey/:token`, `/lp/:slug`, `/f/:slug`, `/lm/:slug`, `/dr/:token` (proposta pública), `/signature/:token` (assinatura), 404 e as boas-vindas em `/onboarding` (na cobertura, o tipo dela é formulário). Todo o resto é trabalho.

### Texto e formato

Frase com só a primeira letra maiúscula. Verbo no botão ("Salvar contato"). `dd/MM/yyyy`, `dd/MM/yyyy HH:mm`, `R$ 1.234,56`, `12,5 %`. Um termo por conceito:

| Usar | Aposentar |
|---|---|
| Conversas | Interações, Interactions |
| Negócio | Deal |
| Funil / Pipeline (só o nome da tela) | Kanban |
| Previsão de vendas | Forecasting, Forecast |
| Ganhos e perdas | Win/Loss |
| Relatórios e análises | Analytics |
| Rede de relacionamento | Network |
| Tentar de novo | Tentar novamente, Retry |

---

# PARTE B — PRÓPRIO DO SINGU (cor e identidade)

## 9. Fontes

Inter (interface), Space Grotesk (títulos `h1`–`h6`; já é a marca) e JetBrains Mono (só código, chave e identificador técnico). Carregamento único em `index.html`, com pesos 400, 500, 600 e 700 em Inter, 600 e 700 em Space Grotesk e 400 em JetBrains Mono. O `@import` de `src/index.css:1` sai.

## 10. Cor

A marca fica. O que muda é **a cor do texto em cima dela** e **a cor quando ela vira texto**, porque hoje os dois casos reprovam no contraste.

### 10.1 Texto sobre fundo colorido ⚙

| Token | Hoje (branco) | Passa a ser | Contraste novo |
|---|---|---|---|
| `--primary-foreground` | 2,85:1 | `232 38% 12%` | 6,26:1 |
| `--secondary-foreground` | 2,94:1 | `232 38% 12%` | 6,07:1 |
| `--accent-foreground` | 2,84 claro · 1,87 escuro | `232 38% 12%` | 6,28 · 9,54 |
| `--success-foreground` | 2,32 · 2,30 | `232 38% 12%` | 7,71 · 7,77 |
| `--info-foreground` | 2,85 · 3,63 | `232 38% 12%` | 6,26 · 4,92 |
| `--destructive-foreground` | 2,75 · 3,78 | mantém branco; o fundo vai a `0 72% 45%` (claro) e `0 84% 50%` (escuro) | 5,81 · 4,53 |

### 10.2 Cor usada como texto ou ícone ⚙

Novo primitivo `--<cor>-text`, ligado por `theme.extend.textColor` em `tailwind.config.ts`. Assim `text-primary`, `text-success` etc. passam a usar o tom legível **sem editar nenhuma tela**.

| Token | Claro | Escuro | Pior caso (fundo tingido a 15 %) |
|---|---|---|---|
| `--primary-text` | `214 100% 43%` | `214 100% 65%` | 4,57 · 4,92 |
| `--secondary-text` | `206 88% 37%` | `206 88% 56%` | 4,58 · 4,81 |
| `--accent-text` | `28 80% 34%` | `172 66% 50%` | 4,67 · 7,00 |
| `--success-text` | `142 55% 30%` | `142 71% 45%` | 4,53 · 5,97 |
| `--warning-text` | `48 95% 25%` | `38 92% 50%` | 4,63 · 6,34 |
| `--destructive-text` | `0 72% 45%` | `0 84% 66%` | 4,53 · 4,57 |
| `--info-text` | `214 100% 43%` | `217 91% 64%` | 4,57 · 4,51 |

### 10.3 Borda de controle ⚙

`--input`: claro `220 14% 58%`, escuro `232 16% 44%` (≥ 3:1 sobre card e fundo; hoje 1,31 e 1,05). `--border` continua discreta: é decoração.

### 10.4 Papéis

* **Ação:** só `primary`. `secondary` deixa de pintar controle neutro (busca, microfone); neutro é `bg-muted`.
* **Estado:** `success`, `warning`, `destructive`, `info`, sempre com ícone ou texto junto.
* **Gráfico:** paleta única `--chart-1` a `--chart-6`, derivada das cores da marca.
* **Intelligence:** `--intel-*` e `--sev-*` passam a apontar para os tokens gerais; o tema âmbar do módulo continua.

---

# PARTE C — TABELA DE MIGRAÇÃO (valor atual → token)

Contagens do inventário (2.071 arquivos em `src/`, sem testes).

## Texto

| Hoje | Usos | Vira |
|---|---|---|
| `text-[7px]` `text-[8px]` `text-[9px]` | 2 · 19 · 193 | `text-xs` (12) |
| `text-[10px]` | 1.531 | `text-xs` (12) |
| `text-[11px]` | 346 | `text-xs` (12) |
| `text-xs` | 4.256 | fica (= `text-small` quando o texto é suave) |
| `text-sm` | 2.967 | fica (= `text-body`) |
| `text-base` | 362 | fica em título de card e mensagem; corpo solto vira `text-sm` |
| `text-lg` | 332 | `text-h2` em seção; `text-h3` em card e modal |
| `text-xl` | 95 | `text-h2` em seção, `text-h1` se for número |
| `text-2xl` | 338 | `text-h1` |
| `text-3xl` | 37 | `text-metric` se for número; `text-h1` se for título |
| `text-4xl` `text-5xl` `text-7xl` | 10 · 2 · 1 | `text-metric` em trabalho; `text-display` em vitrine |
| `fontSize` de 8 a 11 px em estilo inline e em gráfico | 137 | 12 |
| `font-black` | 17 | `font-semibold` |
| `font-bold` em tela de trabalho | 1.020 | `font-semibold` |
| `tracking-wider/widest/tighter/[0.2em]` | 145 | remove |

## Espaço

| Hoje | Usos | Vira |
|---|---|---|
| `1.5` (6 px) fora do kit | 1.381 no total | `2` em gap e margem; fica em selo e chip. Sem etapa própria no plano (a E063 não cobre `1.5` nem `0.5`): troca-se quando a tela for editada por outra etapa |
| `0.5` (2 px) fora do kit | 704 no total | `1` em margem; fica em selo e chip |
| `2.5` · `3.5` | 168 · 6 | `3` · `4` |
| `5` · `7` · `9` · `11` · `14` | 108 · 5 · 36 · 0 · 4 | `4` · `6` · `8` · `12` · `12` |
| `10` · `20` · `24` | 51 · 5 · 5 | `8` · `16` · `16`; `pl-10` de campo com ícone dentro vira `pl-8`, com o ícone em `left-2` |
| `[1px]` · `[1.5px]` · `[2px]` · `[3px]` · `[18px]` · `[30%]` | 4 · 1 · 5 · 2 · 1 · 1 | até 3 px vira `0.5` dentro de selo e chip e `1` no resto; `[18px]` vira `4`; `[30%]` fica, por ser proporção |

## Forma, camada e movimento

| Hoje | Vira |
|---|---|
| `rounded` (450) | `rounded-sm` (4 px) |
| `rounded-md` (422), 10 px | `rounded-md`, 8 px (muda no config) |
| `rounded-sm` (110), 8 px | `rounded-sm`, 4 px (muda no config) |
| `rounded-xl` (160), `2xl` (55), `3xl` (6), `[2rem]`, `[28px]`, `[24px]` | `rounded-lg` (12 px) |
| `shadow-[…]`, `shadow-glow`, `shadow-soft/medium/strong` | uma das 3 sombras ou nenhuma |
| `z-[1]` (3) | `z-10` |
| `z-20` (7) · `z-30` (4) · `z-40` (7) · `z-50` · `z-[60]` · `z-[100]` · `z-[1000]` · `z-[9999]` | nome da escala conforme o papel |
| `duration-300/500/700/1000` | `duration-200` ou `duration-250` |
| `hover:scale-*` (44) | hover de cor |
| `ease-linear` (4) · `ease-out` (4) · `ease-in-out` (1) e as outras 7 `cubic-bezier` em CSS e código | curva padrão `cubic-bezier(0.4, 0, 0.2, 1)`, ou seja, sem classe `ease-*`; giro e barra de progresso contínuos seguem lineares |

## Cor

| Hoje | Vira |
|---|---|
| Paleta crua `green-*`, `emerald-*` | `success` |
| `red-*`, `rose-*` | `destructive` |
| `yellow-*`, `amber-*`, `orange-*` | `warning` |
| `blue-*`, `sky-*`, `cyan-*` | `info` (estado) ou `primary` (ação) |
| `gray-*`, `slate-*`, `zinc-*` | `muted`, `muted-foreground`, `border` |
| `purple-*`, `violet-*`, `pink-*`, `indigo-*` | `chart-*` se for categoria; `primary` nos demais |
| `text-white` sobre cor | `text-<cor>-foreground` |
| hex e `hsl()` em gráfico | `hsl(var(--chart-n))` |

## Controles

| Hoje | Usos | Vira |
|---|---|---|
| `<Button className="h-7">` · `h-8` · `h-6` · `h-5` | 88 · 58 · 45 · 7 | `size="sm"` (32); em linha de tabela com ícone, `size="icon-sm"` |
| `<Button className="h-9">` · `h-11` | 22 · 5 | `size="default"` · `size="lg"` |
| `<CardContent className="p-3/p-4/p-5/p-6/p-8…">` | 251 | sem classe (16 px vem do kit) |
| largura de modal: 16 valores | 105 | `sm` 400 · `md` 512 (padrão) · `lg` 672 · `xl` 896. Sem etapa própria no plano: vale para janela nova e para a que for editada por outra etapa |

## 11. Quando uma tela está aprovada

1. Em 375, 1366 e 1920 px, com nome de 80 caracteres, valor de 9 dígitos, lista vazia, com 1 item e com centenas: sem espaço vazio, sem quebra, nada fora de proporção.
2. Um `h1`, uma ação primária.
3. Em 1366×768 o primeiro dado útil aparece sem rolar; tabela mostra ao menos 8 linhas.
4. `axe` sem violação de contraste, nome de botão ou rótulo de campo.
5. Nenhum valor fora desta página.
