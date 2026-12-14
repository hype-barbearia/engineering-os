---
name: testes
description: Use ao escrever, corrigir ou planejar testes em apps do Engineering OS - unitários (Vitest), integração com Postgres real e isolamento RLS, E2E e acessibilidade (Playwright + axe) - e ao conferir a definição de pronto.
---

# Testes

Leia `~/.engineering-os/docs/qualidade.md`. Para gerar/rodar testes de forma independente, agente `qa`.

## Onde cada teste vai

| O quê | Arquivo | Comando |
|---|---|---|
| Regra de domínio, util | `src/**/x.test.ts` ao lado do código | `npm test` |
| Componente com lógica | `src/**/x.test.tsx` (Testing Library) | `npm test` |
| Caso de uso, RLS, constraint | `tests/integration/x.int.test.ts` | `npm run test:integration` |
| Fluxo no navegador + axe | `e2e/x.spec.ts` | `npm run test:e2e` |

## Teste de isolamento (modelo em `tests/integration/rls-isolation.int.test.ts`)

Crie dois usuários em `auth.users`, uma org para cada; prove que B não lê, não altera (UPDATE direto
retorna 0 linhas), não se insere como membro e que papel `member` recebe `FORBIDDEN`. Depois **desligue a
política** e confirme que o teste falha; religue.

## Regras

- Teste comportamento; nomes em pt-BR descrevendo a regra.
- Integração usa banco local real (`npx supabase start`); o teste recusa banco não local.
- E2E com `getByRole`/`getByLabel`. Sem `waitForTimeout`.
- Teste instável é bug. Não desative sem registrar o motivo e abrir tarefa.
