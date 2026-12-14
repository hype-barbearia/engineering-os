---
name: novo-app
description: Use quando o usuário pedir para criar, começar ou iniciar um app, sistema ou projeto web NOVO do zero. Conduz o processo de 14 etapas do Engineering OS (entender o problema → regras → arquitetura → aprovação) e só então cria o projeto a partir do template hype-barbearia/app-template. Não usar em projetos existentes.
---

# Novo app

Processo completo em `~/.engineering-os/docs/processo.md`. Siga a ordem. **Nada de código ou tela antes
do portão de aprovação.**

## Fase A: descoberta (etapas 1–3), só conversa

Pergunte só o que não dá para deduzir, em blocos curtos:

1. Problema: que dor resolve, para quem, como é feito hoje.
2. Usuários e papéis (quem administra, quem só usa, é multiempresa?).
3. Regras de negócio concretas (numere RN-01, RN-02...). Peça exemplos reais.
4. Fluxos principais e o que fica fora da primeira versão.
5. Dados sensíveis (pessoais, financeiros).
6. Alvo de deploy (pode ficar para depois) e se precisa de back-end separado (padrão: não).

## Fase B: proposta (etapas 4–8)

Use a skill `arquitetura` e, se o escopo for grande, o agente `arquiteto`. Entregue numa única mensagem:

- resumo do produto; módulos; modelo de dados (tabelas, relações, quem vê o quê);
- APIs (Server Actions / Route Handlers) das fatias iniciais;
- riscos e limitações com mitigação (inclua limites de plano do Supabase: 2 projetos grátis por org);
- decisões que dependem do usuário, com recomendação;
- plano de fatias verticais.

**Portão:** espere "aprovado" explícito. Ajuste e reapresente se pedirem mudanças.

## Fase C: criar o projeto

Cheque: `node -v` (24), `gh auth status`, `supabase --version`, `docker info`. Se faltar Docker, avise
que banco local e testes de integração não rodam até instalar.

Pasta padrão: `~/Documents/Sistemas Claude/<nome>/`. Pergunte antes de criar repositório no GitHub.

```bash
# Com o template publicado no GitHub (preferido):
gh repo create <nome> --private --template hype-barbearia/app-template --clone
# Sem GitHub ainda: copie o template local (sem o .git dele)
rsync -a --exclude .git --exclude node_modules --exclude .next \
  "$HOME/Documents/Sistemas Claude/app-template/" "<pasta>/" && git -C "<pasta>" init -b main

cd <pasta>
npm pkg set name=<nome>
npm ci
cp .env.example .env.local
npx supabase start          # copie Publishable/Secret key para .env.local
npm run db:migrate && npm run db:seed
npm run check && npm run build
```

Depois:

1. Preencha `docs/produto.md`, `docs/arquitetura.md`, `docs/seguranca.md` com o que foi aprovado.
2. Atualize `README.md` (nome, descrição) e o `CLAUDE.md` do projeto se houver regra específica.
3. Registre decisões em `docs/adr/` (inclusive o alvo de deploy quando decidido).
4. Ajuste `src/lib/auth/permissions.ts` aos papéis do produto.
5. Commit inicial em português; push só com autorização.

## Fase D: desenvolvimento (etapas 9–14)

Uma fatia por branch. Cada fatia: schema → `npm run db:generate` (revisar SQL, RLS incluso) → caso de
uso com autorização → testes (unit + isolamento RLS) → tela com os 4 estados → `npm run check && npm run
build` → revisão (agentes `revisor-codigo`/`revisor-seguranca`) → PR.

## Se precisar de NestJS

Só com gatilho de `docs/arquitetura.md`, registrado em ADR. Monorepo npm workspaces: `apps/web` (este
template), `apps/api` (NestJS 12), `packages/db`, `packages/domain`.
