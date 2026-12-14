# Infraestrutura, CI/CD e deploy

## Ambientes

| Ambiente | Banco/Auth | Deploy | Quem dispara |
|---|---|---|---|
| development | Supabase local (Docker, `npx supabase start`) | `npm run dev` | você |
| staging | projeto Supabase de staging | workflow `Deploy` → `staging` | você |
| production | projeto Supabase de produção | workflow `Deploy` → `production` | você, só da `main` |

Cada ambiente tem seu próprio projeto Supabase e seus próprios segredos. Nunca aponte staging para o
banco de produção.

**Limite do Supabase Free:** 2 projetos ativos por organização, pausa após 7 dias sem uso e sem backup
baixável. Produção em plano Pro. Decida por app (risco R2/R3/R4).

## CI (GitHub Actions, em todo PR e push na `main`)

| Job | Faz |
|---|---|
| quality | `npm ci` → lint → typecheck → format:check → testes unitários → build |
| integration | Postgres do Supabase (`supabase db start`) → migrations → checa drift do schema → testes de integração |
| e2e | build → Playwright + axe |
| security | gitleaks (histórico) + `npm audit --omit=dev --audit-level=high` |

Branch `main` protegida: merge só com CI verde (configure em *Settings → Branches*).

## Deploy (workflow `Deploy`, manual)

O plano GitHub Free não permite regras de aprovação de Environment em repositório privado. A
aprovação de produção é feita assim:

1. Só quem tem permissão de escrita dispara o workflow.
2. É preciso digitar o nome do ambiente para confirmar.
3. Produção só a partir da `main`.
4. O workflow confere que o CI está verde no commit.
5. Aplica as migrations, depois faz o deploy.

Com GitHub Pro/Team, troque por Environments com *required reviewers* (registre em ADR).

O **alvo de deploy** (Vercel, Cloudflare, VPS com Docker...) é escolhido por projeto. O job `deploy` do
template falha de propósito até ser configurado.

## Docker

- `Dockerfile` multi-stage, `node:24-alpine`, usuário não-root, saída `standalone`, `HEALTHCHECK`.
- `NEXT_PUBLIC_*` entram como build-arg (são embutidas no bundle): uma imagem por ambiente.
- Segredos só em runtime (`-e`/secrets), nunca como build-arg.
- `docker-compose.yml` testa a imagem de produção contra o Supabase local.

## Migrations em produção

- Sempre pelo workflow, nunca da máquina local.
- Conexão de migrations: direta ou pooler em modo session (5432).
- Mudanças destrutivas em duas etapas (expandir → migrar dados → contrair) para não derrubar a
  versão anterior durante o deploy.

## Observabilidade

- Logs: pino em JSON (`LOG_LEVEL`), com redaction.
- `GET /api/health`: liveness (não consulta o banco).
- Erros: Sentry opcional por projeto (registre em ADR se adotar).
- Supabase: Advisors (segurança e performance) revisados antes de cada lançamento.

## Backups

Ver `banco-de-dados.md`. Antes do primeiro lançamento: backup configurado **e** restauração testada.

## Dependências

Dependabot semanal (npm, agrupando minor/patch) e mensal (actions). Major: ler changelog, PR separado.
