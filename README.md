# Engineering OS

O padrão oficial para criar e manter apps com Claude Code: documentos de engenharia, regras e
automações do Claude Code e um template de app pronto para produção.

| Peça | Onde |
|---|---|
| Padrões (este repositório) | `~/Documents/Sistemas Claude/engineering-os` → `~/.engineering-os` |
| Template de app | `~/Documents/Sistemas Claude/app-template` (GitHub: `hype-barbearia/app-template`) |
| Instalação no Claude Code | links em `~/.claude/` |

---

## 1. Instalar ou atualizar

```bash
cd ~/Documents/"Sistemas Claude"/engineering-os
git pull                      # quando houver versão nova
scripts/install.sh --dry-run  # mostra o que mudaria
scripts/install.sh            # aplica (faz backup antes)
scripts/verify.sh             # confere tudo e testa os hooks
```

Depois, reinicie o Claude Code (ou abra `/hooks`) para carregar os hooks.

O instalador:

- move para `~/.claude/backups/engineering-os-<data>/` tudo o que for substituído;
- cria links (não cópias): um `git pull` aqui já atualiza o Claude Code;
- **mescla** hooks e permissões no `~/.claude/settings.json`, preservando plugins, tema e o resto;
- pode rodar quantas vezes quiser.

**Desfazer:** apague os links criados (`~/.engineering-os`, `~/.claude/CLAUDE.md`, as skills e os
agentes listados) e mova de volta o conteúdo da pasta de backup.

## 2. Começar um app novo

No Claude Code, numa pasta vazia ou em `~/Documents/Sistemas Claude`:

> Quero criar um app novo para ...

A skill `novo-app` assume e conduz o processo de 14 etapas (`docs/processo.md`):

1. **Descoberta:** perguntas sobre o problema, os usuários e as regras de negócio.
2. **Proposta:** arquitetura, modelo de dados, riscos, decisões e plano, numa única mensagem.
3. **Você aprova.** Nada de código antes disso.
4. **Criação:** o projeto sai do template, já com auth, multi-tenant, RLS, testes, CI e Docker.
5. **Desenvolvimento em fatias**, cada uma testada e revisada.

Para criar só o esqueleto, sem o processo:

```bash
gh repo create meu-app --private --template hype-barbearia/app-template --clone
cd meu-app && npm ci && cp .env.example .env.local
npx supabase start   # copie as chaves exibidas para .env.local
npm run db:migrate && npm run db:seed && npm run dev
```

## 3. O que o Claude Code passa a fazer sozinho

| Recurso | O que faz |
|---|---|
| `~/.claude/CLAUDE.md` | regras globais, stack padrão, processo |
| Skills (10) | `novo-app`, `arquitetura`, `backend`, `frontend`, `banco-de-dados`, `api-design`, `revisao-seguranca`, `revisao-codigo`, `testes`, `devops`. O Claude carrega a skill certa conforme a tarefa |
| Agentes (4) | `arquiteto` (escreve só em `docs/`), `revisor-codigo` e `revisor-seguranca` (só leem), `qa` (só arquivos de teste). Peça: "use o revisor-seguranca nesta branch" |
| Hook guard-bash | **bloqueia** `git init`/`git clean` na home, `rm -rf` em pastas pessoais, `drizzle-kit push`, `supabase db reset` remoto, `git push --force` na main, leitura de `.env`; **pergunta** antes de `supabase db push`, `DROP`, `git reset --hard` |
| Hook guard-secrets | bloqueia gravar chaves secretas em arquivos de código |
| Hook format-lint | formata e roda o ESLint no arquivo editado* |
| Hook typecheck-stop | roda `tsc` ao fim da resposta se houve mudança em TypeScript* |
| Permissões | Claude não lê `.env*`, `~/.ssh`, `~/.aws`, `~/.claude.json` |

\* Só em projetos com o arquivo `.engineering-os.json` (o template já tem). Projetos antigos não são
tocados.

## 4. Banco de dados no dia a dia

```bash
npx supabase start                 # banco + auth locais (Docker)
# edite src/lib/db/schema/*.ts (tabela + RLS)
npm run db:generate                # gera a migration; LEIA o SQL
npm run db:migrate                 # aplica no local
npm run test:integration           # inclui o teste de isolamento entre organizações
```

Staging e produção recebem migrations **só** pelo workflow *Deploy* do GitHub Actions.
Detalhes em `docs/banco-de-dados.md`.

## 5. Testes e definição de pronto

`npm run check && npm run build` antes de qualquer "pronto"; `npm run test:integration` se mexeu em
banco ou permissão; `npm run test:e2e` para fluxos no navegador e acessibilidade.
Detalhes em `docs/qualidade.md`.

## 6. Publicar

1. PR → CI (lint, tipos, testes, integração com RLS, E2E + axe, gitleaks, audit) verde → merge na `main`.
2. *Actions → Deploy → Run workflow* → escolha `staging`, digite `staging`.
3. Homologue. Depois *Deploy* → `production`, digite `production` (só da `main`).

Na primeira vez, por projeto: criar os projetos Supabase (staging/produção), cadastrar
`STAGING_DATABASE_URL` e `PRODUCTION_DATABASE_URL` nos secrets, proteger a `main`, escolher o alvo de
deploy (skill `devops`) e trocar o passo provisório do `deploy.yml`.

## 7. Manter o Engineering OS

- Mudou um padrão? Edite aqui, `git commit`, `git push`. Decisão relevante vira ADR em `docs/adr/`.
- Mudou o template? Faça no `app-template` com PR; o CI dele valida.
- Revisão trimestral: versões (Node, Next, Drizzle 1.0, TypeScript), Dependabot, riscos abaixo.
- Rode `scripts/verify.sh` depois de atualizar o Claude Code.

## 8. Riscos conhecidos

| # | Risco | Situação |
|---|---|---|
| R1 | Drizzle conecta como usuário privilegiado (ignora RLS) | mitigado por `withUser()` + teste de isolamento |
| R2 | Supabase Free: 2 projetos por organização (a Hype já usa 2) | decidir por app: Pro, outra org ou staging local |
| R3 | Projetos Free pausam após 7 dias | aceitável só para staging |
| R4 | Free sem backup baixável | produção em Pro; `pg_dump` agendado opcional |
| R5 | GitHub Free sem aprovação de Environments em repo privado | deploy manual com confirmação e portões (ADR-0004) |
| R6 | Drizzle 1.0 e TypeScript 7 vão exigir migração | versões travadas; migrar via ADR |
| R7 | Login não funciona dentro do container local (`docker compose`) | o servidor no container não alcança o Supabase Auth do host; teste login com `npm run dev` ou `npm start` |
| R8 | Manutenção do próprio OS | template com CI próprio; revisão trimestral |

## Estrutura

```
engineering-os/
├── README.md               este manual
├── docs/                   padrões (processo, arquitetura, banco, segurança, frontend, qualidade, infra) + ADRs
├── claude/
│   ├── CLAUDE.md           regras globais (→ ~/.claude/CLAUDE.md)
│   ├── skills/             10 skills (→ ~/.claude/skills/)
│   ├── agents/             4 agentes (→ ~/.claude/agents/)
│   ├── hooks/              scripts dos hooks
│   └── settings.fragment.json   hooks + permissões mesclados no settings.json
└── scripts/
    ├── install.sh          instala/atualiza (com backup)
    ├── verify.sh           confere a instalação e testa os hooks
    └── validation/         apoio para validar o template sem Docker
```
