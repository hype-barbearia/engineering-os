---
name: revisao-codigo
description: Use para revisar código em apps do Engineering OS contra os padrões (camadas, nomes, testes, estados de tela, simplicidade) antes de abrir ou aprovar um PR. Complementa o /code-review embutido do Claude Code.
---

# Revisão de código

1. `/code-review` (embutido) encontra bugs de correção.
2. Este checklist verifica aderência ao Engineering OS. Para revisão independente, agente `revisor-codigo`.

## Checklist

**Arquitetura**
- [ ] Camadas respeitadas (o lint pega imports; verifique também a *lógica* no lugar certo)
- [ ] Regra de negócio no `domain`, não na action nem no componente
- [ ] Sem abstração prematura; sem código morto ou comentado

**Correção**
- [ ] Casos de borda: lista vazia, valor nulo, concorrência (unique), permissão negada
- [ ] Transação onde há mais de uma escrita
- [ ] Erros tratados e mensagens úteis

**Testes**
- [ ] Regra nova tem teste unitário; banco/permissão tem integração; fluxo crítico tem E2E
- [ ] Testes falhariam se o código estivesse errado

**UI**
- [ ] Quatro estados; acessibilidade; textos em pt-BR

**Higiene**
- [ ] Nomes claros em inglês no código, textos de UI em pt-BR
- [ ] `.env.example` atualizado; migration incluída; docs/ADR se a decisão importa
- [ ] `npm run check && npm run build` verdes

Relate por prioridade: bloqueia merge → deveria mudar → sugestão.
