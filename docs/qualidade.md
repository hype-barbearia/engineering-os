# Qualidade: definição de pronto e testes

## Definição de pronto

Uma tarefa só está pronta quando:

1. `npm run check` passa (lint sem warnings, tipos, formatação, testes unitários).
2. `npm run build` passa.
3. Regras de negócio novas têm teste unitário (em `domain/`).
4. Mudança em banco, RLS ou permissão tem teste de integração (`npm run test:integration`).
5. Toda tabela multi-tenant tem teste provando que a org A não vê, não altera e não entra na org B.
6. Fluxo crítico novo (login, objeto principal, pagamento) tem E2E.
7. Revisão: agente `revisor-codigo` (+ `revisor-seguranca` se tocar auth, dados ou entradas) e você.
8. O que não pôde ser validado está dito explicitamente.

**Sem meta de cobertura em %.** Cobertura alta com testes vazios não protege nada. A regra é:
regra crítica sem teste = não está pronto.

## Pirâmide de testes

| Tipo | Ferramenta | O que cobre | Onde |
|---|---|---|---|
| Unitário | Vitest (jsdom) | regras de domínio, utilitários, componentes com lógica | `src/**/*.test.ts(x)` |
| Integração | Vitest (node) + Postgres real | casos de uso, repositórios, RLS, constraints | `tests/integration/*.int.test.ts` |
| E2E | Playwright | fluxos críticos no navegador | `e2e/*.spec.ts` |
| Acessibilidade | axe + Playwright | WCAG 2.1 AA | `e2e/` |

## Boas práticas

- Teste o comportamento, não a implementação.
- Nomes de teste em português, descrevendo a regra ("membro comum não pode renomear").
- Integração usa banco local real, nunca mock do banco para testar RLS.
- Teste de segurança deve **falhar** se a proteção for removida (prove isso uma vez ao escrevê-lo).
- Dados de teste únicos por execução (UUIDs) e limpeza no `afterAll`.
- E2E com seletores acessíveis (`getByRole`, `getByLabel`), não CSS.
- Teste instável é bug: corrija ou remova, não ignore.

## Hooks automáticos (Claude Code, em projetos com `.engineering-os.json`)

| Quando | O quê |
|---|---|
| Depois de editar `.ts/.tsx/...` | Prettier + ESLint no arquivo |
| Ao terminar a resposta | `next typegen` + `tsc --noEmit` se houve mudança em TypeScript |

Testes completos rodam na definição de pronto e no CI, não em hook (lento demais).
