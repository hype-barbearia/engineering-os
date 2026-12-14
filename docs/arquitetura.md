# Arquitetura padrão

## Monólito modular primeiro

Um único app Next.js, dividido em módulos por área de negócio. Separar em serviços só quando houver
motivo concreto (ver "Quando usar NestJS"). Microsserviços cedo demais custam deploy, observabilidade e
consistência sem trazer benefício.

```
src/
├── app/                  1. APRESENTAÇÃO: rotas, layouts, páginas, Server Actions finas
├── modules/<modulo>/
│   ├── domain/           3. REGRAS DE NEGÓCIO: funções puras, tipos, schemas zod
│   ├── application/      2. APLICAÇÃO: casos de uso (validar → autorizar → executar → auditar)
│   ├── infrastructure/   4. PERSISTÊNCIA: consultas Drizzle
│   ├── ui/               componentes do módulo
│   └── index.ts          API pública (servidor)
├── integrations/         6. INTEGRAÇÕES EXTERNAS: um adaptador por serviço
├── lib/                  5. INFRAESTRUTURA: db, auth, env, logger, erros, supabase
└── components/           UI compartilhada (components/ui = shadcn gerado)
```

## Regras de dependência (impostas pelo ESLint do template)

| Camada | Pode importar | Não pode importar |
|---|---|---|
| `app/` | módulos (`@/modules/x`, `@/modules/x/ui`), `lib/auth`, `components` | `lib/db`, `drizzle-orm`, `postgres` |
| `domain/` | zod, outros arquivos de `domain/` | framework, banco, `lib/`, outras camadas |
| `application/` | `domain/`, `infrastructure/`, `lib/` | `app/` |
| `infrastructure/` | `lib/db`, `domain/` (tipos) | `app/`, `ui/` |
| `ui/`, `components/` | `domain/` (schemas/tipos), `components/` | `lib/db`, `infrastructure/` |
| outro módulo | só `@/modules/x` (index) | interior do módulo |

## SOLID e injeção de dependência, sem cerimônia

- **Responsabilidade única:** caso de uso faz uma coisa; repositório só consulta; domínio só decide.
- **Dependências explícitas:** casos de uso recebem `actor` e entrada; repositórios recebem a transação.
  Isso é injeção de dependência por parâmetro; não usamos container de DI no Next.js.
- **Integrações atrás de interface:** `src/integrations/<servico>/` exporta funções com tipos próprios do
  app. Trocar de provedor = trocar o adaptador.
- **Abstração só quando houver segundo uso.** Três linhas repetidas são melhores que uma abstração errada.

## Caso de uso (padrão)

```ts
export async function renameOrganization(actor: Actor, raw: RenameOrganizationInput) {
  const input = renameOrganizationInput.parse(raw)          // 1. valida
  return withUser(actor, async (tx) => {                    // 3. transação com RLS
    const role = await findRole(tx, input.organizationId, actor.userId)
    if (!role) throw new NotFoundError()                    // 2. autoriza
    if (!can(role, "organization:update")) throw new ForbiddenError()
    await updateOrganizationName(tx, input.organizationId, input.name)
    await recordAudit(tx, { /* ... */ })                    // 4. audita
  })
}
```

## Next.js 16: pontos que mudam o jeito de escrever

- `middleware.ts` virou `proxy.ts` (export `proxy`). Proxy não é camada de autorização.
- Cache Components ligado: leitura de cookies/sessão precisa estar dentro de `<Suspense>`.
- Server Actions são endpoints públicos: valide e autorize dentro de cada uma.
- Checagem de acesso perto dos dados (casos de uso), nunca só no layout.
- Antes de usar uma API do Next, leia `node_modules/next/dist/docs/` (o `AGENTS.md` do template manda).

## Quando usar NestJS

Só quando aparecer pelo menos um:

- app mobile ou terceiros consumindo uma API pública;
- processamento pesado ou longo em segundo plano;
- mais de um front-end;
- equipe de back-end separada.

Aí vira monorepo (npm workspaces): `apps/web`, `apps/api`, `packages/db`, `packages/domain`. Como as regras
já estão em `domain/` e o acesso a dados em `infrastructure/`, a migração é mover pastas. Registre em ADR.

## Integrações externas

- Um adaptador por serviço em `src/integrations/<servico>/`, com `server-only`.
- Entrada de webhooks: verificar assinatura antes de qualquer coisa; idempotência por id do evento.
- Timeouts e tratamento de erro explícitos; nunca deixar exceção do provedor vazar para o usuário.
