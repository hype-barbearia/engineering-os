---
name: devops
description: Use ao configurar ou mudar CI/CD (GitHub Actions), Docker, ambientes (dev/staging/produção), segredos de deploy, migrations em produção, backups, monitoramento ou o alvo de deploy de um app do Engineering OS.
---

# DevOps

Leia `~/.engineering-os/docs/infraestrutura.md`.

## Regras

- Produção: só pelo workflow `Deploy` (manual, confirmação digitada, `main`, CI verde). Nunca da máquina.
- Migrations antes do deploy, pelo workflow, com `PRODUCTION_DATABASE_URL` (conexão session/direta).
- Segredos: GitHub Secrets (`STAGING_*`, `PRODUCTION_*`) e painel do provedor. Nunca em arquivo versionado.
- Imagem Docker: build com `NEXT_PUBLIC_*` do ambiente; segredos só em runtime.
- Toda mudança de workflow passa pelo CI em PR antes de entrar na `main`.
- Ações de terceiros fixadas por major (`@v7`); Dependabot atualiza.

## Escolher o alvo de deploy (pergunte ao usuário, registre em ADR)

| Alvo | Bom para | Atenção |
|---|---|---|
| Vercel | Next.js sem esforço, previews por PR | custo por uso; plano Hobby não é para uso comercial |
| Cloudflare (OpenNext) | custo baixo, edge | adaptação do Next; teste bem Server Actions e cache |
| VPS + Docker | controle total, custo fixo | você cuida de TLS, atualizações, backups, monitoramento |

Depois de escolher: substitua o passo "Alvo de deploy não configurado" em `.github/workflows/deploy.yml`.

## O que precisa de ação do usuário

Criar projetos Supabase, contas no provedor, secrets no GitHub, proteção da `main`, domínio/DNS.
Prepare os comandos e textos; ele executa as partes que exigem login ou pagamento.
