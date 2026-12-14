#!/usr/bin/env bash
# Engineering OS — confere se a instalação está íntegra e se os hooks funcionam.
# Uso: scripts/verify.sh   (sai com código 1 se algo falhar)
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
CLAUDE_DIR="$HOME/.claude"
LINK="$HOME/.engineering-os"
fails=0

ok()   { printf '  ✓ %s\n' "$*"; }
bad()  { printf '  ✗ %s\n' "$*"; fails=$((fails + 1)); }
warn() { printf '  ! %s\n' "$*"; }

echo "Ferramentas"
for t in jq git node npm gh; do
  command -v "$t" >/dev/null && ok "$t" || bad "$t não encontrado"
done
node_major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
[ "$node_major" = 24 ] && ok "Node 24" || warn "Node $node_major (padrão é 24)"
command -v supabase >/dev/null && ok "supabase CLI" || warn "supabase CLI ausente"
if command -v docker >/dev/null && docker info >/dev/null 2>&1; then ok "Docker rodando"
else warn "Docker ausente ou parado (banco local e testes de integração não rodam)"; fi

echo "Links"
[ "$(readlink "$LINK" 2>/dev/null)" = "$REPO" ] && ok "~/.engineering-os" || bad "~/.engineering-os não aponta para $REPO"
[ "$(readlink "$CLAUDE_DIR/CLAUDE.md" 2>/dev/null)" = "$LINK/claude/CLAUDE.md" ] && ok "CLAUDE.md" || bad "~/.claude/CLAUDE.md não é o link do Engineering OS"
for dir in "$REPO"/claude/skills/*/; do
  n="$(basename "$dir")"
  p="$CLAUDE_DIR/skills/$n"
  if [ -L "$p" ] && [ -f "$p/SKILL.md" ]; then
    grep -q "^name: $n$" "$p/SKILL.md" && ok "skill $n" || bad "skill $n: 'name:' não bate com a pasta"
  else bad "skill $n não instalada"; fi
done
for f in "$REPO"/claude/agents/*.md; do
  n="$(basename "$f")"
  [ -L "$CLAUDE_DIR/agents/$n" ] && [ -f "$CLAUDE_DIR/agents/$n" ] && ok "agente ${n%.md}" || bad "agente ${n%.md} não instalado"
done

echo "settings.json"
S="$CLAUDE_DIR/settings.json"
if jq -e . "$S" >/dev/null 2>&1; then
  ok "JSON válido"
  for h in guard-bash guard-secrets format-lint typecheck-stop; do
    jq -e --arg h "$h" '[.hooks[]?[]?.hooks[]?.command] | any(contains($h))' "$S" >/dev/null \
      && ok "hook $h registrado" || bad "hook $h ausente"
  done
  jq -e '.permissions.deny | index("Read(**/.env.local)")' "$S" >/dev/null \
    && ok "leitura de .env bloqueada" || bad "permissões deny ausentes"
else bad "settings.json inválido ou ausente"; fi

echo "Hooks executáveis"
for h in "$REPO"/claude/hooks/*.sh; do
  [ "$(basename "$h")" = lib.sh ] && continue
  [ -x "$h" ] && ok "$(basename "$h")" || bad "$(basename "$h") sem permissão de execução"
done

echo "Hooks: testes de comportamento"
H="$LINK/claude/hooks"
decision() { # decision <hook> <json>  → deny | ask | allow
  local out; out="$(printf '%s' "$2" | "$H/$1" 2>/dev/null)"
  [ -z "$out" ] && { echo allow; return; }
  printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecision // "allow"'
}
bash_case() { # bash_case <esperado> <comando>
  local json; json="$(jq -n --arg c "$2" '{tool_name:"Bash",tool_input:{command:$c}}')"
  local got; got="$(decision guard-bash.sh "$json")"
  [ "$got" = "$1" ] && ok "$1: $2" || bad "esperado $1, veio $got: $2"
}
bash_case deny  "git init ~"
bash_case deny  "cd ~ && git init"
bash_case deny  "git clean -fdx"
bash_case deny  "rm -rf ~"
bash_case deny  "npx drizzle-kit push"
bash_case deny  "git push --force origin main"
bash_case deny  "cat .env.local"
bash_case ask   "supabase db push"
bash_case allow "npm run check"
bash_case allow "rm -rf node_modules .next"

secret_case() { # secret_case <esperado> <arquivo> <conteudo>
  local json; json="$(jq -n --arg f "$2" --arg c "$3" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}')"
  local got; got="$(decision guard-secrets.sh "$json")"
  [ "$got" = "$1" ] && ok "$1: escrever em $2" || bad "esperado $1, veio $got: $2"
}
fake_key="sb_secret_$(printf 'a%.0s' $(seq 1 40))"
secret_case deny  "/tmp/x/src/config.ts" "const k = \"$fake_key\""
secret_case allow "/tmp/x/.env.local" "SUPABASE_SERVICE_ROLE_KEY=$fake_key"
secret_case allow "/tmp/x/.env.example" "DATABASE_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres"

echo
if [ "$fails" -eq 0 ]; then echo "Tudo certo."; else echo "$fails problema(s)."; exit 1; fi
