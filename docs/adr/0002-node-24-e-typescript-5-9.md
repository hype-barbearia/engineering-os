# ADR-0002: Node 24 LTS e TypeScript 5.9

- **Data:** 2026-12-14
- **Status:** aceita

## Contexto
Node 26 é o LTS ativo; Node 24 está em manutenção até abr/2028. TypeScript 7.0 é a `latest`, mas
`typescript-eslint` e `eslint-config-next` suportam só até < 6.1. O `create-next-app` 16.5 instala TS ^5 (5.9).

## Decisão
- Node **24** (`.nvmrc`, `engines`, imagem `node:24-alpine`).
- TypeScript **5.9** (o que o Next instala e o lint suporta). A proposta da Fase 2 dizia 6.0; corrigido aqui.

## Consequências
- Ecossistema estável hoje. Revisar em 2027: Node 26 e TS 6/7 quando `typescript-eslint` suportar.
