---
name: api-design
description: Use ao definir contratos de Server Actions, Route Handlers, webhooks ou uma API pública (REST/OpenAPI) em apps do Engineering OS - formatos de entrada e saída, erros, versionamento, paginação, idempotência.
---

# Design de APIs

## Qual mecanismo usar

| Caso | Use |
|---|---|
| Formulário/ação da própria UI | Server Action (`authedAction`) |
| Leitura para a própria UI | Server Component chamando o caso de uso (sem API) |
| Webhook de terceiro, health, callback de auth | Route Handler (`route.ts`) |
| Mobile/terceiros consumindo | Route Handlers versionados (`/api/v1/...`) + OpenAPI; avalie NestJS |

## Contrato de Server Action

- Entrada: um objeto validado por um schema zod do domínio (o mesmo do formulário).
- Saída: `ActionResult<T>` (`{ ok: true, data }` ou `{ ok: false, error: { code, message, fieldErrors? } }`).
- Códigos: `UNAUTHENTICATED`, `FORBIDDEN`, `NOT_FOUND`, `VALIDATION`, `CONFLICT`, `RATE_LIMITED`, `INTERNAL`.
- Retorne só o necessário (ids, slug), nunca a linha inteira do banco.

## API REST pública

- Recursos no plural, `kebab-case`; `GET/POST/PATCH/DELETE`; status HTTP corretos (201, 204, 400, 401,
  403, 404, 409, 422, 429).
- Erro: `{ "error": { "code": "...", "message": "..." } }`, sem stack.
- Paginação por cursor (`?cursor=&limit=`, limite máximo).
- Autenticação por token com escopo; rate limit; `Idempotency-Key` em `POST` que cria recurso.
- Versão no caminho (`/v1`); mudança incompatível = nova versão.
- Documente em OpenAPI (`docs/api/openapi.yaml`).

## Webhooks recebidos

Verificar assinatura com segredo (comparação em tempo constante) → responder 2xx rápido → processar de
forma idempotente pelo id do evento → registrar falhas.
