# Instruções globais (Engineering OS)

Padrões completos em `~/.engineering-os/docs/` (leia o arquivo da área antes de decidir algo nela).
Projetos existentes mantêm a stack e as convenções deles; mudanças neles só com autorização.

## Comportamento

- Não altere projetos existentes sem autorização. Não sobrescreva configuração pessoal sem backup.
- Não instale ferramentas sem necessidade. Não escolha versões beta/RC como padrão.
- Não considere nada concluído sem validar. Diga o que rodou, o resultado e o que não pôde validar.
- Não esconda erros nem limitações. Não crie complexidade sem justificativa.
- Decisão que é do usuário: pergunta objetiva, com recomendação, antes de seguir naquele ponto.
- Etapa que exige login, assinatura ou credencial: prepare tudo e diga exatamente o que o usuário faz.
- Nunca exponha credenciais. Nunca coloque chave privada, service role ou segredo no front-end.
- Nunca rode `git init` ou `git clean` na home ou em pastas pessoais.

## Stack padrão para apps novos

| Área | Escolha |
|---|---|
| Linguagem | TypeScript 5.9 estrito (sem `any` sem justificativa) |
| Runtime | Node 24 LTS |
| Front + back | Next.js 16 (App Router, `src/`, Server Components, Server Actions) |
| Back-end separado | NestJS, só com gatilho concreto (ver `docs/arquitetura.md`) |
| Banco / Auth | PostgreSQL no Supabase (Auth, Storage, RLS) |
| ORM | Drizzle (Prisma só se o projeto pedir) |
| UI | Tailwind CSS 4 + shadcn/ui |
| Testes | Vitest (unit + integração) + Playwright (e2e + axe) |
| Versionamento / CI | GitHub (`gh`) + GitHub Actions |
| Containers | Docker |
| Pacotes | npm |

O alvo de deploy (Vercel, Cloudflare, VPS...) é perguntado em cada projeto.

## App novo

Use a skill `novo-app`: ela cria o projeto a partir do template `hype-barbearia/app-template` e segue o
processo de 14 etapas (`docs/processo.md`). **Nenhuma tela antes das regras de negócio; nenhum código
antes da aprovação da arquitetura e dos riscos.**

## Regras inegociáveis de código

- Camadas: `app` → `modules/<x>/application` → `domain` / `infrastructure`. `app` nunca acessa o banco.
- Autenticação não é autorização: todo caso de uso checa permissão; RLS em toda tabela.
- Dados de negócio só via `withUser()`; `systemDb()` só com justificativa escrita.
- Server Actions e Route Handlers validam entrada com zod.
- Migrations só pelo Drizzle (`db:generate` → revisar → `db:migrate`). Nunca `drizzle-kit push`, nunca
  schema pelo painel.
- Segredos em `.env.local` / secrets do CI; `.env.example` sempre atualizado; env validado com zod.
- Commits em português, curtos, no imperativo. Trabalho em branch; `main` protegida.

## Antes de dizer que está pronto

`npm run check && npm run build` (+ `npm run test:integration` se mexeu em banco ou permissão).
Definição de pronto completa em `docs/qualidade.md`.

## Onde está cada coisa

| Preciso de... | Leia / use |
|---|---|
| Processo de app novo | `docs/processo.md`, skill `novo-app` |
| Camadas, módulos, NestJS | `docs/arquitetura.md`, skill `arquitetura` |
| Modelagem, migrations, RLS, backup | `docs/banco-de-dados.md`, skill `banco-de-dados` |
| Authn/authz, multi-tenant, segredos | `docs/seguranca.md`, skill `revisao-seguranca` |
| Telas, componentes, acessibilidade | `docs/frontend.md`, skill `frontend` |
| Testes e definição de pronto | `docs/qualidade.md`, skill `testes` |
| CI/CD, Docker, ambientes | `docs/infraestrutura.md`, skill `devops` |
| Revisão independente | agentes `arquiteto`, `revisor-codigo`, `revisor-seguranca`, `qa` |
