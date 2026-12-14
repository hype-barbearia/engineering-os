---
name: frontend
description: Use ao criar ou alterar telas, componentes, formulários, layout ou estilos em apps do Engineering OS (Next.js + Tailwind + shadcn/ui com Base UI). Aplica o design system, os quatro estados de tela e as regras de acessibilidade.
---

# Front-end

Leia `~/.engineering-os/docs/frontend.md`. Para direção visual de produto novo, combine com a skill
`frontend-design`.

## Checklist de toda tela

- [ ] Server Component por padrão; `"use client"` só no componente interativo
- [ ] Dados buscados no servidor via caso de uso (nunca banco direto em `src/app`)
- [ ] Leitura de sessão/cookies dentro de `<Suspense>` (Cache Components)
- [ ] Estados: carregando (Skeleton), vazio (`EmptyState`), erro (`error.tsx`/`ErrorState`), sucesso
- [ ] `PageHeader` com um único `<h1>`
- [ ] Formulário: RHF + `zodResolver` com o schema do domínio; `fieldErrors` do servidor em `setError`
- [ ] Ação destrutiva com `ConfirmDialog`
- [ ] Rótulos, `aria-*`, foco visível, teclado; ícones decorativos `aria-hidden`
- [ ] Só tokens do tema (nada de cor hex solta)
- [ ] Funciona em 375px de largura

## shadcn/ui

- `npx shadcn@latest add <componente>`; não edite `src/components/ui/` à mão.
- Base UI: composição por `render`, não `asChild` (`<Button render={<Link href="/x" />}>`).
- Tabelas: `DataTable` (TanStack Table v9) com colunas declaradas fora do componente.

## Textos

pt-BR, diretos, sem jargão. Erro diz o que aconteceu e o que fazer. Datas/moedas com `Intl`.
