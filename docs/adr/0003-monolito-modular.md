# ADR-0003: monólito modular em Next.js

- **Data:** 2026-12-14
- **Status:** aceita

## Contexto
Apps de negócio pequenos e médios, um desenvolvedor + Claude Code.

## Decisão
Um app Next.js com módulos por área (`domain/application/infrastructure/ui`), fronteiras impostas pelo
ESLint. NestJS só com gatilho concreto (API pública, mobile, jobs pesados, equipe separada).

## Consequências
Um deploy, uma base de código, transações simples. Separar depois é mover pastas, porque as regras já
estão isoladas.
