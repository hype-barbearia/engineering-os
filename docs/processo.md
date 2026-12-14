# Processo obrigatório para apps novos

Vale para todo app novo. Projetos existentes adotam por partes, sempre com autorização.

**Princípio:** nenhuma tela antes de entender as regras de negócio; nenhuma linha de código antes
de você aprovar a arquitetura e os riscos.

## As 14 etapas

| # | Etapa | Artefato | Quem |
|---|---|---|---|
| 1 | Entender o problema | `docs/produto.md` → Problema | você + Claude |
| 2 | Levantar requisitos | `docs/produto.md` → Usuários, Regras (RN-xx) | você + Claude |
| 3 | Definir funcionalidades | `docs/produto.md` → Fluxos, Fora do escopo | você + Claude |
| 4 | Propor arquitetura | `docs/arquitetura.md` + ADRs | agente `arquiteto` |
| 5 | Modelar o banco | diagrama + `src/lib/db/schema/*` (ainda sem migration) | `arquiteto` + skill `banco-de-dados` |
| 6 | Definir APIs | contratos de Server Actions / Route Handlers | skill `api-design` |
| 7 | Revisar segurança | `docs/seguranca.md` preenchido | agente `revisor-seguranca` |
| 8 | Planejar a implementação | lista de fatias verticais, em ordem | Claude |
| ⛔ | **Portão de aprovação** | você aprova arquitetura, modelo, riscos e plano | **você** |
| 9 | Desenvolver | uma fatia por branch/PR | Claude |
| 10 | Testar | testes junto com o código (ver `qualidade.md`) | Claude + agente `qa` |
| 11 | Revisar código | `revisor-codigo` + `revisor-seguranca` + você | agentes + você |
| 12 | Homologar | deploy em staging, você testa | você |
| 13 | Publicar | deploy manual de produção | você dispara |
| 14 | Monitorar | logs, erros, backups conferidos | Claude ajuda |

## Como o Claude apresenta o portão (etapa ⛔)

Antes de qualquer código, numa única mensagem:

1. Resumo do produto em 5 linhas.
2. Módulos e responsabilidades.
3. Modelo de dados (tabelas, relações, quem enxerga o quê).
4. Riscos e limitações, com mitigação.
5. Decisões que dependem de você (perguntas objetivas, com recomendação).
6. Plano de fatias.

Só segue com "aprovado" explícito.

## Fatia vertical

Uma fatia entrega um pedaço usável de ponta a ponta: schema + migration + RLS + caso de uso +
testes + tela. Evite "fazer todo o banco, depois todas as telas".

## Mudanças em apps existentes

1. Ler o `CLAUDE.md` e os `docs/` do projeto.
2. Propor a mudança e o impacto; esperar autorização se mexer em banco, auth ou deploy.
3. Mesma definição de pronto (`qualidade.md`).
