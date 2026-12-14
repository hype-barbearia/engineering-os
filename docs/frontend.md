# Front-end e design system

Tailwind CSS 4 + shadcn/ui (Base UI). Server Components por padrão; `"use client"` só onde há
interação.

## Tokens

Cores, raio, fontes e espaçamentos ficam em **um único arquivo**: `src/app/globals.css`
(variáveis CSS + `@theme`). Personalizar a marca de um produto = editar esse arquivo.
Nunca use cor "solta" (`bg-[#123456]`) em componente; use os tokens (`bg-primary`, `text-muted-foreground`).

## Componentes

| Onde | O quê |
|---|---|
| `src/components/ui/` | gerado pelo `npx shadcn add`. Não edite à mão (é sobrescrito) |
| `src/components/` | componentes próprios compartilhados |
| `src/modules/<x>/ui/` | componentes de um módulo |

Base do template: `PageHeader`, `DataTable` (TanStack Table v9), `EmptyState`, `ErrorState`,
`ConfirmDialog`, formulário padrão (react-hook-form + zod + `Field`), layout com `Sidebar`, `Skeleton`.

shadcn com Base UI usa a prop `render` (não `asChild`):
`<Button render={<Link href="/app" />}>Entrar</Button>`.

## Toda tela trata quatro estados

1. **Carregando:** `<Suspense fallback={<Skeleton/>}>` ou `loading.tsx`.
2. **Vazio:** `EmptyState` dizendo o que é e qual o próximo passo.
3. **Erro:** `error.tsx` / `ErrorState`, mensagem genérica e "tentar novamente".
4. **Sucesso:** o conteúdo. Ações dão retorno (`toast`).

## Formulários

- react-hook-form + `zodResolver` com o **mesmo schema** que o servidor usa.
- Server Action retorna `ActionResult`; erros de campo voltam em `fieldErrors` e vão para `setError`.
- Botão desabilitado e com texto de progresso durante o envio.
- Envio por `onSubmit` (react-hook-form ou `event.preventDefault()`), não `<form action={fn}>`: a
  action do React limpa o formulário ao terminar, e depois de um erro o usuário redigita tudo.

## Acessibilidade (obrigatória)

- Um `<h1>` por página; hierarquia de títulos sem pular nível.
- Todo campo com `<label>`; erros ligados ao campo (`aria-invalid`).
- Ícones decorativos com `aria-hidden`; botões só com ícone têm `aria-label`.
- Contraste AA; foco sempre visível; tudo operável por teclado.
- Testes E2E rodam axe (WCAG 2.1 AA) nas páginas principais.

## Responsividade

Mobile-first, breakpoints padrão do Tailwind. A `Sidebar` vira gaveta no celular.

## Performance

- Server Components buscam dados; cliente recebe só o necessário por props.
- Listas grandes: paginar no servidor (`searchParams`).
- Imagens com `next/image`; fontes com `next/font`.

## Idioma

Interface em pt-BR (`<html lang="pt-BR">`). Datas e moedas com `Intl` (`pt-BR`, `BRL`).
