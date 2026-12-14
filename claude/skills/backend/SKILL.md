---
name: backend
description: Use ao implementar lógica de servidor em apps do Engineering OS - casos de uso, Server Actions, Route Handlers, repositórios Drizzle, integrações e jobs. Garante validação, autorização, transação e auditoria no padrão do template.
---

# Back-end

Referências: `~/.engineering-os/docs/arquitetura.md`, `docs/seguranca.md`, `docs/banco-de-dados.md`.
Antes de usar APIs do Next.js, leia `node_modules/next/dist/docs/` (Next 16 mudou bastante).

## Receita de um caso de uso

1. **Domínio** (`modules/<x>/domain`): schema zod da entrada + regras puras + testes unitários.
2. **Repositório** (`infrastructure`): funções que recebem `tx: Transaction`; sem regra de negócio.
3. **Caso de uso** (`application`):
   - `schema.parse(raw)` (defesa em profundidade);
   - `withUser(actor, async (tx) => { ... })`;
   - buscar papel → `NotFoundError` se não for membro → `ForbiddenError` se `!can(role, perm)`;
   - executar; `recordAudit(tx, ...)` em operações críticas.
4. **Exportar** no `modules/<x>/index.ts`.
5. **Server Action** em `src/app/.../actions.ts`:
   `export const fazerAlgo = authedAction(schema, (input, actor) => casoDeUso(actor, input))`
   + `revalidatePath`/`revalidateTag` se mudar dados exibidos.

## Regras

- Erros: lance `AppError` e subclasses; o `authedAction` converte para resposta segura.
- Unicidade: trate `23505` pelo nome da constraint e devolva `ConflictError`.
- `systemDb()` só com comentário justificando (seed, job interno, webhook com assinatura verificada).
- Route Handler público: valide entrada, aplique rate limit se for sensível, nunca retorne stack.
- Webhook: verificar assinatura → idempotência pelo id do evento → processar.
- Logs com `logger` (pino); nada de `console.log`; nunca logar segredo ou dado pessoal desnecessário.
- Sessão: `getCurrentActor()`/`requireActor()`; leitura de sessão em página fica dentro de `<Suspense>`.
