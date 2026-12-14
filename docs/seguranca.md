# Segurança

## Princípios

1. **Autenticação ≠ autorização.** Estar logado só diz quem é; o que pode fazer é decidido por papel,
   no caso de uso, e reforçado pelo RLS.
2. **Defesa em profundidade:** validação no cliente (UX) + validação no servidor (segurança) + RLS (rede
   de proteção).
3. **Menor privilégio:** chave de serviço só no servidor; conexão privilegiada só para tarefas de sistema.
4. **Falhar fechado:** na dúvida, negar. Erro inesperado vira mensagem genérica.

## Autenticação

- Supabase Auth com `@supabase/ssr` (cookies httpOnly). O `proxy.ts` renova a sessão.
- Identidade no servidor: `supabase.auth.getClaims()` (valida o JWT). Nunca `getSession()` para decidir
  quem é o usuário no servidor.
- Login com mensagem genérica ("e-mail ou senha incorretos"); não revelar se o e-mail existe.
- Redirecionamento pós-login validado (`safeNextPath`) contra open redirect.
- Produção: confirmação de e-mail ligada, política de senha, rate limit do Auth revisado no painel.

## Autorização (RBAC por organização)

- Papéis em `memberships.role` (`owner`, `admin`, `member`; extensível).
- Permissões num único mapa (`src/lib/auth/permissions.ts`), testado.
- Todo caso de uso chama `can(role, permissao)` antes de agir.
- Recurso de outra organização responde **não encontrado**, não "proibido" (não confirma existência).
- RLS como segunda camada (ver `banco-de-dados.md`).

## Multi-tenant (SaaS/B2B)

- `organization_id not null` em toda tabela de negócio.
- RLS com `private.is_org_member()` / `private.has_org_role()`.
- Teste de isolamento obrigatório para cada tabela nova.
- Nunca confie em `organization_id` vindo do cliente sem checar que o usuário é membro dela.

## Entradas e saídas

- zod em toda Server Action (`authedAction`), Route Handler e formulário.
- Server Actions são endpoints públicos: o Next protege a origem, mas validação e autorização são suas.
- SQL só parametrizado (Drizzle / `sql\`\``). SQL montado com concatenação é proibido.
- React escapa por padrão; `dangerouslySetInnerHTML` só com conteúdo sanitizado e justificativa.
- Uploads: validar tipo e tamanho no servidor; Storage com políticas por organização.

## Segredos

| Onde | O quê |
|---|---|
| `.env.local` (fora do git) | desenvolvimento |
| Secrets do GitHub Actions | CI e deploy (`STAGING_*`, `PRODUCTION_*`) |
| Painel do provedor de deploy | runtime de produção |
| `.env.example` (no git) | só nomes e valores locais sem segredo |

- **Nunca** chave de serviço, `sb_secret_*` ou URL de banco remoto em código ou em `NEXT_PUBLIC_*`.
- Arquivos com segredos importam `server-only` (o build falha se forem parar no navegador).
- Hooks do Claude Code bloqueiam gravar segredos conhecidos e ler `.env*`; gitleaks no CI.
- Vazou? Gire a chave primeiro, investigue depois.

## Cabeçalhos HTTP (template)

`X-Content-Type-Options`, `X-Frame-Options: DENY`, `Referrer-Policy`, `Permissions-Policy`, CSP base
(`frame-ancestors 'none'`, `object-src 'none'`, `base-uri 'self'`, `form-action 'self'`) e HSTS em produção.
CSP de scripts com nonce quando houver scripts de terceiros.

## Logs e dados pessoais

- pino em JSON com redaction (senha, token, cookie, CPF, cartão).
- Não logar corpo de requisição inteiro.
- `logging: { serverFunctions: false }` no `next.config`: em dev o Next imprime os argumentos de
  cada Server Action no terminal, senhas incluídas.
- LGPD: registrar em `docs/produto.md` quais dados pessoais existem, por quê e por quanto tempo.

## Dependências

- `npm audit --omit=dev --audit-level=high` no CI; Dependabot semanal.
- Versões estáveis; nada de beta/RC como padrão.
- Pacote novo: conferir mantenedor, popularidade e se é realmente necessário.

## Checklist de revisão (usado pelo agente `revisor-seguranca`)

- [ ] Toda Server Action/Route Handler valida entrada com zod
- [ ] Todo caso de uso checa permissão com `can()` e usa `withUser()`
- [ ] Toda tabela nova tem RLS + políticas + teste de isolamento
- [ ] Nenhum `systemDb()` sem justificativa
- [ ] Nenhum segredo em código, `NEXT_PUBLIC_*`, log ou mensagem de erro
- [ ] Redirecionamentos validados; nada de URL vinda do usuário sem checagem
- [ ] Mensagens de erro genéricas para o usuário
- [ ] Webhooks com verificação de assinatura e idempotência
- [ ] Uploads validados no servidor
