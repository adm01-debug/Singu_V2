# Arquivo — worktree `rtetos`

Branch: `copilot/feat-tetos-rodizio-ajustaveis-151215-1546`
Data: 2026-12-15

## Por que foi arquivado e não descartado

Os 4 arquivos abaixo estavam staged (A) no worktree `rtetos` e **não existem na `main`**.
Foram comparados byte a byte (`git hash-object`) com a branch da PR **#859**
(`copilot/chore-consolida-resgates-261219`), onde o trabalho está completo — front, hook,
regras, teste e a migration `20261216090000_rodizio_tetos_ajustaveis.sql`:

| arquivo | resultado |
|---|---|
| `src/components/rodizio-acoes/TetosRodizioCard.tsx` | IDÊNTICO ao da #859 |
| `src/hooks/__tests__/rodizioTetos.test.ts` | IDÊNTICO ao da #859 |
| `src/hooks/rodizioTetos.regras.ts` | IDÊNTICO ao da #859 |
| `src/hooks/useRodizioTetos.ts` | IDÊNTICO ao da #859 |

Conclusão: zero trabalho único. O conteúdo deste diretório está preservado na #859.
