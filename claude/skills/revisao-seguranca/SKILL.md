---
name: revisao-seguranca
description: Use para revisar segurança de mudanças em apps do Engineering OS - autorização, RLS, multi-tenant, segredos, validação de entrada, redirecionamentos, webhooks. Complementa o /security-review embutido do Claude Code com o checklist do Engineering OS.
---

# Revisão de segurança

1. Rode `/security-review` (embutido) para a varredura geral, se a mudança estiver em uma branch.
2. Aplique o checklist de `~/.engineering-os/docs/seguranca.md` (seção "Checklist de revisão") ao diff.
3. Para revisão independente e profunda, use o agente `revisor-seguranca`.

## Onde olhar primeiro

- `git diff` em: `src/app/**/actions.ts`, `route.ts`, `src/modules/*/application`, `src/lib/db/schema`,
  `drizzle/*.sql`, `src/lib/auth`, `next.config.ts`, `.github/workflows`, `.env.example`.
- Busque: `systemDb(`, `dangerouslySetInnerHTML`, `sql.raw`, `getSession(`, `NEXT_PUBLIC_`,
  `service_role`, `redirect(` com valor vindo do usuário.

## Formato do relatório

Para cada achado: severidade (crítica/alta/média/baixa), arquivo:linha, cenário de ataque concreto,
correção sugerida. Sem achado inventado: se não há problema, diga isso.
