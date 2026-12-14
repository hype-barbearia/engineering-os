# Engineering OS — Proposta de arquitetura (Fase 2)

Status: **aprovada e implementada** · 2026-12-14 (ver "Divergências na implementação" no fim)

Este documento propõe como o Engineering OS será organizado, quais versões serão adotadas, como o
Claude Code será configurado e quais riscos existem. Mantido como registro histórico; os padrões vigentes estão nos demais arquivos de `docs/`.

---

## 1. Visão geral: três peças

| Peça | O que é | Onde mora |
|---|---|---|
| **Engineering OS** | Os padrões (documentos), as regras do Claude Code (CLAUDE.md, skills, agentes, hooks) e os scripts de instalação | `~/Documents/Sistemas Claude/engineering-os` → GitHub `hype-barbearia/engineering-os` (privado) |
| **Template de app** | Um app Next.js vazio, mas completo (auth, banco, testes, CI, Docker), pronto para virar um produto | GitHub `hype-barbearia/app-template` (privado, marcado como *template repository*) |
| **Instalação local** | Links do `~/.claude` apontando para o Engineering OS | `~/.claude/` |

Por que o template é um repositório separado: o GitHub cria um app novo a partir dele com um comando
(`gh repo create meu-app --template hype-barbearia/app-template`), e o próprio template roda CI a cada mudança,
então ele nunca "apodrece" sem ninguém perceber.

Por que links e não cópias: atualizar o padrão vira `git pull` no Engineering OS; o Claude Code passa a enxergar
a nova versão na hora, em todos os projetos.

### Estrutura do repositório `engineering-os`

```
engineering-os/
├── README.md                 ← manual de uso (Fase 5)
├── docs/
│   ├── processo.md           ← fluxo obrigatório de 14 etapas
│   ├── arquitetura.md        ← camadas, módulos, quando usar NestJS
│   ├── banco-de-dados.md     ← modelagem, migrations, RLS, backup, auditoria
│   ├── seguranca.md          ← authn, authz, multi-tenant, secrets, checklist
│   ├── frontend.md           ← design system, componentes, acessibilidade
│   ├── qualidade.md          ← definição de pronto, estratégia de testes
│   ├── infraestrutura.md     ← ambientes, CI/CD, deploy, logs, monitoramento
│   └── adr/                  ← registro de decisões (por que Drizzle, por que Node 24…)
├── claude/
│   ├── CLAUDE.md             ← instruções globais (vira ~/.claude/CLAUDE.md)
│   ├── skills/               ← skills do Engineering OS
│   ├── agents/               ← agentes especializados
│   └── hooks/                ← scripts dos hooks
└── scripts/
    ├── install.sh            ← liga tudo no ~/.claude (com backup antes)
    └── verify.sh             ← confere se a instalação está íntegra
```

---

## 2. Versões adotadas (conferidas em 2026-12-14)

Critério: **última versão estável** que seja compatível com todo o resto. Nada de beta/RC como padrão.

| Peça | Versão | Observação |
|---|---|---|
| Node.js | **24 LTS** | Em manutenção até abr/2028; já instalado. Node 26 é o LTS ativo desde out/2026 — migrar em 2027 via ADR, quando o ecossistema tiver rodado nele por mais tempo. |
| TypeScript | **5.9** | ⚠️ Corrigido na implementação (ADR-0002): o `create-next-app` instala TS ^5 e o lint suporta < 6.1. TS 7 quebraria o lint. |
| Next.js | 16.5 | App Router, Server Components |
| React | 19.3 | |
| Tailwind CSS | 4.3 | |
| shadcn/ui (CLI) | 4.x | |
| Drizzle ORM / drizzle-kit | 0.45 / 0.31 | ⚠️ A 1.0 está em RC; travar na 0.45 e migrar quando sair estável. |
| zod | 4.x | |
| react-hook-form | 7.x | |
| @supabase/supabase-js / @supabase/ssr | 2.x / 0.12 | |
| postgres (driver) | 4.x | |
| Vitest | 5.x | |
| Playwright | 1.66 | |
| ESLint / Prettier | 10 / 3 | |
| NestJS | 12 | só quando houver back-end separado |
| pino | 10 | logs estruturados |
| PostgreSQL | 17 | o que o Supabase usa hoje |

Atualizações: **Dependabot** (já vem no GitHub, sem instalar nada) abre PRs semanais; o CI valida cada um.

---

## 3. ORM: Drizzle (decisão confirmada)

| Critério | Drizzle | Prisma |
|---|---|---|
| Estabilidade hoje | 0.45 estável; 1.0 em RC (vai ter mudanças) | ⚠️ a tag "latest" do npm aponta para **8.0.0-rc** — versão não final como padrão |
| Tipagem | Excelente, schema em TS | Excelente, schema em linguagem própria |
| SQL e Postgres | SQL explícito; suporta RLS (`pgPolicy`) no próprio schema | Abstrai o SQL; RLS e políticas ficam fora do schema |
| Supabase + pooler | Funciona direto (`prepare: false`) | Funciona, com mais configuração |
| Produtividade inicial | Boa | Um pouco maior (Prisma Studio, migrations mais automáticas) |

**Decisão: Drizzle.** A integração com RLS é o fator decisivo para multi-tenant. O risco (mudanças na 1.0) é
mitigado travando a versão e migrando uma vez, com ADR e testes.

---

## 4. Arquitetura padrão dos apps

### Monólito modular em Next.js

```
src/
├── app/                       ← 1. APRESENTAÇÃO: rotas, layouts, páginas, Server Actions finas
├── modules/
│   └── <dominio>/             ← um módulo por área de negócio (ex.: agendamentos, financeiro)
│       ├── domain/            ← 3. REGRAS DE NEGÓCIO: funções puras, sem banco nem framework
│       ├── application/       ← 2. APLICAÇÃO: casos de uso; validam entrada, checam permissão, orquestram
│       ├── infrastructure/    ← 4. PERSISTÊNCIA: repositórios Drizzle
│       └── ui/                ← componentes específicos do módulo
├── integrations/              ← 6. INTEGRAÇÕES EXTERNAS: WhatsApp, pagamentos, e-mail (um adaptador cada)
├── lib/                       ← 5. INFRAESTRUTURA: db, auth, env, logger, erros
└── components/ui/             ← shadcn/ui (compartilhado)
```

Regras (verificadas pelo ESLint, não só escritas):
- `app/` só chama `application/`. Nunca acessa o banco direto.
- `domain/` não importa nada de `infrastructure/`, `app/` ou bibliotecas de framework.
- Um módulo não importa o interior de outro módulo; usa o que ele exporta no `index.ts`.
- Injeção de dependência simples: casos de uso recebem repositórios por parâmetro (fácil de testar). Sem container de DI no Next.js; o NestJS já tem o seu.

### Quando usar NestJS

Só quando um destes aparecer: app mobile ou terceiros consumindo uma API pública; processamento pesado em
segundo plano; mais de um front-end; equipe separada de back-end. Aí vira monorepo (npm workspaces):
`apps/web`, `apps/api`, `packages/db`, `packages/domain`. Como as regras já estão isoladas em `domain/`,
a migração é mover pastas, não reescrever.

---

## 5. Banco de dados

- **Chaves:** `id uuid` (gerado pelo banco), `created_at`/`updated_at` em toda tabela; FKs sempre declaradas com `on delete` explícito.
- **Integridade:** `not null` por padrão, `check` para regras simples, `unique` onde o negócio exige. Índice em toda FK e em toda coluna usada em filtro frequente.
- **Multi-tenant:** tabelas `organizations` e `memberships (user_id, organization_id, role)`. Toda tabela de negócio tem `organization_id not null` + RLS.
- **Migrations:** só pelo Drizzle (`drizzle/`), revisadas no PR, aplicadas pelo CI. **`drizzle-kit push` é proibido** fora do banco local (bloqueado por hook).
- **Seed:** `npm run db:seed` só para local/staging; nunca em produção.
- **Transações:** todo caso de uso que grava em mais de uma tabela usa transação.
- **Auditoria:** tabela `audit_log` + gatilho nas tabelas críticas (quem, quando, o quê, antes/depois).
- **Backup:** ver risco R4 abaixo.

---

## 6. Segurança

- **Autenticação:** Supabase Auth via `@supabase/ssr` (cookies httpOnly, renovação no middleware).
- **Autorização em duas camadas:** (1) casos de uso checam papel/permissão explicitamente; (2) RLS no banco como rede de segurança. Ver risco R1.
- **RBAC:** papéis por organização (`owner`, `admin`, `member` + extensível); permissões em um único arquivo, testadas.
- **Entradas:** zod em toda Server Action, Route Handler e formulário.
- **Secrets:** `.env.local` local, secrets do GitHub no CI (Environments se o plano permitir, ver R5), variáveis do provedor no deploy. `service_role` só em arquivos marcados `server-only` (o build falha se vazar para o browser).
- **XSS/CSRF/headers:** React escapa por padrão; Server Actions têm proteção de origem; cabeçalhos de segurança (CSP, HSTS etc.) no `next.config`.
- **Rate limiting:** em login, cadastro e endpoints públicos; implementação escolhida conforme o deploy.
- **Logs:** pino com campos sensíveis ocultados automaticamente (senha, token, CPF, cartão).
- **SQL Injection:** só queries parametrizadas (Drizzle); SQL cru exige revisão.
- **CI:** varredura de secrets (gitleaks) e `npm audit` em todo PR.

---

## 7. Front-end e design system

- Tokens (cores, raio, fontes, espaçamento) em **um único arquivo CSS** (`@theme` do Tailwind 4). Personalizar um produto = trocar esse arquivo.
- Componentes base no template: `PageHeader`, `DataTable` (TanStack Table), `Form` (RHF + zod), `ConfirmDialog`, `EmptyState`, `ErrorState`, skeletons de carregamento, layout com navegação lateral e mobile.
- Toda rota com `loading.tsx` e `error.tsx`.
- Acessibilidade: `eslint-plugin-jsx-a11y` + verificação automática com axe nos testes E2E.
- Mobile-first; breakpoints padrão do Tailwind.

---

## 8. Qualidade: definição de pronto

Uma funcionalidade só está pronta quando:
1. `lint`, `typecheck`, `test` e `build` passam.
2. Regras de negócio novas têm testes unitários (em `domain/`).
3. Repositórios e políticas RLS têm testes de integração contra Postgres real (Supabase local).
4. Toda tabela multi-tenant tem um teste provando que a organização A **não** vê dados da organização B.
5. Fluxos críticos (login, criar/editar o objeto principal, pagamento) têm teste E2E.
6. Passou por code review (agente revisor + você).

Sem meta de cobertura em %. A meta é: regra crítica sem teste = não está pronto.

---

## 9. Infraestrutura e deploy

| Ambiente | Banco | Deploy | Quando |
|---|---|---|---|
| development | Supabase local (Docker) | `npm run dev` | sempre |
| staging | projeto Supabase separado | automático ao entrar na `main` | após PR aprovado |
| production | projeto Supabase de produção | **manual**, após checks verdes | quando você disparar |

Pipeline: PR → lint, typecheck, testes, build, E2E, varredura de segurança → merge na `main` → migrations
+ deploy em staging → você homologa → dispara produção (migrations + deploy).

- Docker: Dockerfile multi-stage (imagem final mínima, usuário não-root) + `docker-compose` para dev.
- Logs: pino em JSON. Erros: Sentry (opcional, conta gratuita, decidido por projeto).
- Alvo de deploy: continua sendo escolhido por projeto (Vercel, Cloudflare, VPS com Docker).

---

## 10. Claude Code

### CLAUDE.md global
Reescrito para ser **curto** (regras inegociáveis + processo) e apontar para os documentos do Engineering OS
por import (`@docs/...`). Assim o Claude lê os detalhes só quando precisa, sem pesar toda conversa.

### CLAUDE.md por projeto
Vem no template, com seções a preencher: o que é o produto, glossário do domínio, módulos, decisões
específicas, comandos. Complementa o global; nunca o contradiz.

### Skills (9 pedidas + evolução da `novo-app`)
`arquitetura`, `backend`, `frontend`, `banco-de-dados`, `api-design`, `revisao-seguranca`,
`revisao-codigo`, `testes`, `devops` e `novo-app`. A `novo-app` passa a seguir o processo de 14 etapas e criar
o app a partir do template, em vez de montar tudo do zero.

O Claude Code já tem `/code-review` e `/security-review` embutidos. As skills de revisão **complementam**
esses comandos com os checklists do Engineering OS; não os duplicam.

### Agentes: proposta de 4, não 7

| Agente | Faz | Pode escrever? |
|---|---|---|
| `arquiteto` | Lê requisitos e código, propõe arquitetura, modelagem e riscos | Não (só documentos em `docs/`) |
| `revisor-codigo` | Revisa diffs contra os padrões | Não |
| `revisor-seguranca` | Revisa authz, RLS, secrets, entradas | Não |
| `qa` | Escreve e roda testes | Só em arquivos de teste |

Por que não criar `backend`, `frontend` e `banco` como agentes que escrevem código: três agentes editando
o mesmo app ao mesmo tempo causam conflitos, e cada um começa sem o contexto da conversa. O conhecimento de
cada área fica nas skills, que a sessão principal usa. Agentes que só leem (ou só escrevem testes) não
conflitam entre si. Se surgir um caso real para mais agentes, adicionamos.

### Hooks

| Quando | O que faz |
|---|---|
| Antes de comandos no terminal | **Bloqueia**: `git init`/`git clean` na home, `rm -rf` em pastas fora do projeto, `drizzle-kit push` fora do local, `supabase db reset` remoto, `git push --force` na `main`, comandos que imprimem `.env` |
| Antes de escrever arquivos | Bloqueia gravação de chaves secretas conhecidas (service_role, tokens) no código |
| Depois de editar `.ts`/`.tsx` | Formata com Prettier e roda ESLint só no arquivo editado (rápido) |
| Ao encerrar uma tarefa | Roda `typecheck` se houve mudanças em TypeScript |

Testes completos **não** rodam em hook (lento demais); rodam na definição de pronto e no CI.

### Permissões
Negar leitura de `.env*` (exceto `.env.example`), de `~/.ssh` e do `~/.claude.json`.

### MCP
**Nenhuma instalação nova.** GitHub já está coberto pelo `gh`; Supabase já está conectado pelo claude.ai;
documentação se consulta pela web. Recomendação: usar o MCP do Supabase só para leitura em produção.

---

## 11. Processo obrigatório para apps novos

| Etapa | Artefato | Quem |
|---|---|---|
| 1–3 Problema, requisitos, funcionalidades | `docs/produto.md` | você + Claude |
| 4 Arquitetura | `docs/arquitetura.md` + ADRs | agente `arquiteto` |
| 5 Modelagem | diagrama + `schema.ts` | `arquiteto` + skill banco |
| 6 APIs | contratos (Server Actions / OpenAPI se houver API pública) | skill api-design |
| 7 Segurança | checklist de ameaças preenchido | `revisor-seguranca` |
| 8 Plano | fatias verticais em ordem | Claude |
| — **Portão** | **você aprova arquitetura + riscos antes de qualquer código** | você |
| 9–10 Desenvolvimento + testes | PRs pequenos, cada um com testes | Claude + `qa` |
| 11 Code review | `revisor-codigo` + `revisor-seguranca` | agentes + você |
| 12 Homologação | staging | você |
| 13 Deploy | produção manual | você dispara |
| 14 Monitoramento | logs, erros, backups conferidos | Claude ajuda |

---

## 12. Riscos e limitações

| # | Risco | Mitigação |
|---|---|---|
| R1 | **O Drizzle conecta ao banco como superusuário e ignora o RLS.** Se a checagem de permissão falhar no código, o RLS não protege. | Wrapper `withUser(user, tx)` que abre transação com o papel `authenticated` e as claims do usuário, fazendo o RLS valer também nas queries do servidor. Conexão administrativa isolada e só para tarefas de sistema. Testes de isolamento obrigatórios. |
| R2 | Supabase gratuito permite **2 projetos ativos por organização** — a org da Hype já tem 2. Staging + produção por app exige plano pago ou outra organização. | Decidir por app: plano Pro, organização separada, ou staging só local no começo. |
| R3 | Projetos gratuitos do Supabase **pausam após 7 dias sem uso** (afeta staging). | Aceitável para staging; produção em plano pago. |
| R4 | Plano gratuito do Supabase **não tem backup baixável**. | Produção em plano Pro (backup diário) ou Action agendada com `pg_dump` para armazenamento externo. |
| R5 | **GitHub Environments em repositório privado exigem plano pago** (Pro/Team). A conta `hype-barbearia` é pessoal e o plano não aparece para o token, provavelmente Free. Sem Environments não há secrets por ambiente nem aprovação obrigatória. | No plano Free: secrets do repositório com prefixo (`STAGING_*`, `PROD_*`) e deploy de produção só por disparo manual (`workflow_dispatch`). Se assinar o GitHub Pro (US$ 4/mês), passa a usar Environments com aprovação. |
| R6 | Drizzle 1.0 e TypeScript 7 vão exigir migração em 2027. | Versões travadas, Dependabot, migração planejada via ADR. |
| R7 | **Docker ainda não instalado.** Sem ele não dá para validar banco local, testes de integração e containers na Fase 4. | Você instala antes da Fase 4. |
| R8 | O Engineering OS vira mais uma coisa para manter. | Template com CI próprio; revisão trimestral de versões. |

---

## 13. Decisões que dependem de você

1. **Node 24 ou 26?** Recomendo 24 agora (detalhe na seção 2).
2. **4 agentes em vez de 7** (seção 10)?
3. **Template em repositório separado** (seção 1)?
4. **GitHub Free ou Pro?** Free funciona com deploy manual; Pro (US$ 4/mês) dá aprovação formal e secrets por ambiente (R5).
5. Aprovação geral para iniciar a **Fase 3 (implementação)**.

---

## Divergências na implementação (Fase 3)

| Proposta | Implementado | Motivo |
|---|---|---|
| TypeScript 6.0 | TypeScript 5.9 | é o que o Next 16.5 instala e o lint suporta (ADR-0002) |
| Staging automático ao entrar na `main` | Deploy manual para staging e produção | o alvo de deploy é decidido por projeto; o workflow tem os portões prontos (ADR-0004) |
| Auditoria por trigger com antes/depois | Auditoria gravada pelo caso de uso, na mesma transação | mais simples e testável; trigger fica como opção para tabelas críticas (`docs/banco-de-dados.md`) |
| `middleware.ts` | `proxy.ts` | renomeado no Next 16 |
| `output: standalone` sempre | só no build do Docker (`BUILD_STANDALONE=1`) | `next start` não funciona com standalone |
| TanStack Table v8 | v9 (estável atual) | API nova (`useTable`, `tableFeatures`) |
