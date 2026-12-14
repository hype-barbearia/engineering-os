---
name: banco-de-dados
description: Use ao modelar tabelas, criar ou revisar migrations Drizzle, escrever políticas RLS, índices, constraints, seed, auditoria ou backup em apps do Engineering OS (Postgres/Supabase + Drizzle).
---

# Banco de dados

Leia `~/.engineering-os/docs/banco-de-dados.md`. Para detalhes de Postgres/Supabase, as skills
`supabase` e `postgres-best-practices` (plugins) complementam.

## Nova tabela de negócio: passo a passo

1. Em `src/lib/db/schema/<modulo>.ts`:
   - `id uuid pk defaultRandom`, `organizationId uuid not null` → FK `organizations` (`onDelete` explícito);
   - `createdAt`/`updatedAt`; `not null` por padrão; `unique`/`check` com nome;
   - índices: cada FK + filtros frequentes, compostos começando por `organization_id`;
   - `pgPolicy` para `select`/`insert`/`update`/`delete` `to: authenticatedRole`, usando
     `private.is_org_member(organization_id)` / `private.has_org_role(organization_id, array[...]::text[])`;
   - `.enableRLS()`.
2. Exporte no `schema/index.ts`.
3. `npm run db:generate` → **leia o SQL gerado** (RLS habilitado? políticas certas? FKs e índices?).
4. Função, trigger ou dado: `npx drizzle-kit generate --custom --name <nome>` e escreva o SQL.
   Funções `SECURITY DEFINER` sempre com `set search_path = ''` e nomes qualificados.
5. `npm run db:migrate` no banco local.
6. Teste de isolamento em `tests/integration/` (org A × org B: ler, alterar, inserir) e prove que ele
   falha se a política for removida.

## Proibido

- `drizzle-kit push`, mudar schema pelo painel, editar migration já aplicada.
- Tabela em `public` sem RLS.
- Política `using (true)` para `authenticated` em dado multi-tenant.
- Renomear/apagar coluna em uso no mesmo deploy (use expandir → migrar → contrair).

## Consultas

- Sempre dentro de `withUser()`. Evite N+1 (join ou `inArray`). Pagine listas.
- `EXPLAIN ANALYZE` em consultas de listagem grandes antes de lançar.
