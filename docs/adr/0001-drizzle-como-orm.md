# ADR-0001: Drizzle como ORM padrão

- **Data:** 2026-12-14
- **Status:** aceita

## Contexto
Precisamos de um ORM TypeScript para Postgres/Supabase com multi-tenant via RLS.

## Opções
1. **Drizzle 0.45**: schema em TS, SQL explícito, políticas RLS (`pgPolicy`) no próprio schema, sem engine binária, funciona com o pooler (`prepare: false`). A 1.0 está em RC.
2. **Prisma**: ótima DX, mas a tag `latest` do npm aponta para 8.0.0-rc (não final) e RLS/políticas ficam fora do schema.

## Decisão
Drizzle 0.45 / drizzle-kit 0.31, travados. Prisma só se um projeto pedir.

## Consequências
- RLS versionado junto com as tabelas.
- O Drizzle conecta como usuário privilegiado: mitigado por `withUser()` + testes de isolamento (risco R1).
- Migração para a 1.0 quando sair estável, via novo ADR.
- drizzle-kit 0.31 traz um esbuild antigo (0.18, alerta GHSA-67mh-4wv8-2f99) via `@esbuild-kit/core-utils`.
  O template corrige com `overrides` no `package.json`, forçando esse pacote a usar `esbuild ^0.25.12`
  (mesma versão que o próprio drizzle-kit já usa). Validado: `npm audit` com 0 alertas, `generate`,
  `migrate` e testes de integração passando. **Remover o override** quando um drizzle-kit estável
  deixar de depender de `@esbuild-kit` (a linha 1.0, hoje em RC, já não depende). Se uma atualização do
  drizzle-kit quebrar com o override, rode `npx drizzle-kit generate` para conferir antes de removê-lo.
