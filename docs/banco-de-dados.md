# Banco de dados

PostgreSQL (Supabase) + Drizzle ORM. O schema mora em TypeScript (`src/lib/db/schema/`), as migrations
em `drizzle/`, e as políticas RLS junto com as tabelas.

## Modelagem

- **Chave primária:** `id uuid primary key default gen_random_uuid()`.
- **Datas:** `created_at timestamptz not null default now()` e `updated_at` em toda tabela mutável.
- **Multi-tenant:** toda tabela de negócio tem `organization_id uuid not null references organizations(id)`.
- **Nomes:** tabelas no plural, `snake_case`; colunas `snake_case`; no TS, `camelCase` (o Drizzle mapeia).
- **Dinheiro:** `numeric(12,2)` ou inteiro em centavos. Nunca `float`.
- **Enums:** `pgEnum` para conjuntos estáveis; tabela de referência se o usuário puder editar.
- **JSON:** `jsonb` só para dados realmente sem estrutura; tipar com `.$type<>()`.

## Integridade

- `not null` por padrão; anule só com motivo.
- FKs sempre declaradas, com `on delete` explícito (`restrict` por padrão; `cascade` só para filhos que
  não fazem sentido sem o pai).
- `unique` onde o negócio exige (com nome de constraint, para tratar o erro `23505` no caso de uso).
- `check` para regras simples (valor ≥ 0, datas em ordem).
- Índice em toda FK e em toda coluna de filtro frequente. Índice composto começando por `organization_id`.

## Transações

Todo caso de uso que grava em mais de uma tabela roda numa transação. No template, `withUser()` já abre
uma transação por chamada: tudo dentro do callback é atômico.

## Migrations

| Faça | Não faça |
|---|---|
| Alterar o schema TS → `npm run db:generate` → revisar o SQL → commit | `drizzle-kit push` (bloqueado por hook) |
| Migration custom (`drizzle-kit generate --custom`) para funções, triggers, dados | Mudar schema pelo painel do Supabase |
| Aplicar em staging/produção pelo workflow `Deploy` | Editar migration já aplicada em algum ambiente |
| Migrations que não quebram a versão anterior do app (expandir → migrar → contrair) | Renomear/apagar coluna em uso no mesmo deploy |

O CI confere que o schema TS e as migrations estão em sincronia (`drizzle-kit generate` não pode gerar nada).

## RLS (Row Level Security)

**Autenticação não é autorização.** Um usuário logado só pode ver e alterar o que o papel dele permite,
na organização dele.

1. Toda tabela em `public` tem RLS ligado (`.enableRLS()` / `pgPolicy`).
2. Políticas separadas por operação (`select`, `insert`, `update`, `delete`) e por papel `authenticated`.
3. Checagens de pertencimento usam funções em `private` (SECURITY DEFINER, `set search_path = ''`)
   para evitar recursão de políticas e não expor as funções pela API.
4. `anon` não recebe política nenhuma salvo exceção documentada.
5. O Drizzle conecta como usuário privilegiado e **ignora RLS**. Por isso todo acesso a dados de negócio
   passa por `withUser(actor, fn)`, que faz `set local role authenticated` e define as claims do usuário.
   `systemDb()` (sem RLS) só com comentário justificando.
6. Toda tabela multi-tenant tem teste de isolamento: org A não lê, não altera e não se insere na org B.

## Auditoria

- Tabela `audit_logs` só de inserção (sem política de `update`/`delete`).
- O caso de uso grava o evento na mesma transação da operação (`organization.created`, etc.).
- Para tabelas críticas (financeiro, permissões), considere trigger com antes/depois: registre em ADR.
- Nunca grave segredo, senha ou dado de cartão em `metadata`.

## Seed

- `npm run db:seed` (scripts/seed.ts) recusa qualquer banco que não seja local.
- Dados de staging: script separado e idempotente, nunca com dados reais de clientes.

## Backup e recuperação

| Plano Supabase | Backup | O que fazer |
|---|---|---|
| Free | sem backup baixável | aceitável só para staging/protótipo |
| Pro | diário (7 dias) | padrão para produção |
| Pro + PITR | ponto no tempo | dados financeiros ou de alto valor |

Complemento recomendado: workflow agendado com `pg_dump` para armazenamento externo criptografado.
Teste a restauração pelo menos uma vez antes do lançamento.

## Conexões

- App (serverless/servidor): pooler do Supabase em modo transaction (porta 6543), com `prepare: false`.
- Migrations: conexão direta ou pooler em modo session (porta 5432).
