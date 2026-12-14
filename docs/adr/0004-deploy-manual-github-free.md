# ADR-0004: deploy manual via workflow_dispatch (GitHub Free)

- **Data:** 2026-12-14
- **Status:** aceita

## Contexto
Regras de aprovação de Environments em repositórios privados exigem GitHub Pro/Team. A conta usada é Free.

## Decisão
Workflow `Deploy` manual com: confirmação digitada, produção só da `main`, CI verde obrigatório no
commit, migrations antes do deploy. Segredos com prefixo (`STAGING_*`, `PRODUCTION_*`).

## Consequências
Sem segundo aprovador formal. Se assinar o Pro, migrar para Environments com *required reviewers*.
