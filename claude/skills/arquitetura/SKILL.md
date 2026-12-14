---
name: arquitetura
description: Use ao desenhar ou mudar a arquitetura de um app (módulos, camadas, fronteiras, integrações, quando separar back-end em NestJS) ou ao propor a arquitetura na etapa 4 do processo de app novo. Aplica o padrão de monólito modular do Engineering OS.
---

# Arquitetura

Leia `~/.engineering-os/docs/arquitetura.md` antes de propor algo.

## Como trabalhar

1. Parta do domínio: liste substantivos (entidades) e verbos (casos de uso) de `docs/produto.md`.
2. Agrupe em módulos por área de negócio (não por tipo técnico). Um módulo = uma linguagem coerente.
3. Para cada módulo: entidades, casos de uso, quem pode executar cada um, tabelas.
4. Integrações externas: um adaptador em `src/integrations/<servico>/`, com interface própria do app.
5. Identifique o que exige transação, auditoria, job assíncrono ou idempotência.
6. Registre cada decisão não óbvia em `docs/adr/NNNN-*.md` (modelo em `docs/adr/0000-modelo.md`).

## Saída esperada

- Tabela de módulos (responsabilidade, entidades, casos de uso).
- Diagrama simples (texto/mermaid) do fluxo principal.
- Riscos e alternativas descartadas, com motivo.

## Evite

- Microsserviços ou NestJS sem gatilho concreto.
- Camadas "por precaução" (repositório genérico, factory, container de DI).
- Módulo importando interior de outro módulo (use o `index.ts`).
