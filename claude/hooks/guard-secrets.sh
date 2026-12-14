#!/usr/bin/env bash
# Engineering OS — PreToolUse (Write|Edit|MultiEdit)
# Impede gravar segredos reais em arquivos que podem ir para o git.
# .env, .env.local e similares (ignorados pelo git) são permitidos; .env.example não.
set -uo pipefail

input="$(cat)"
file="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"
content="$(printf '%s' "$input" | jq -r '[.tool_input.content, .tool_input.new_string, (.tool_input.edits // [] | map(.new_string) | join("\n"))] | map(select(. != null)) | join("\n")')"
[ -z "$content" ] && exit 0

base="$(basename "$file")"
case "$base" in
  .env.example|.env.sample|.env.template) ;;           # nunca pode ter segredo
  .env|.env.local|.env.*.local|.env.development|.env.test|.env.secrets) exit 0 ;;
esac

patterns=(
  '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----'
  'AKIA[0-9A-Z]{16}'
  'gh[pousr]_[A-Za-z0-9]{36,}'
  'github_pat_[A-Za-z0-9_]{40,}'
  'sk_live_[A-Za-z0-9]{16,}'
  'rk_live_[A-Za-z0-9]{16,}'
  'sb_secret_[A-Za-z0-9_-]{16,}'
  'xox[abposr]-[A-Za-z0-9-]{10,}'
  'sk-ant-[A-Za-z0-9_-]{20,}'
  'sk-(proj-)?[A-Za-z0-9]{32,}'
  'AIza[0-9A-Za-z_-]{35}'
  '(SERVICE_ROLE_KEY|SECRET_KEY|PRIVATE_KEY|API_SECRET)[[:space:]]*[:=][[:space:]]*["'"'"']?[^[:space:]"'"'"'$]{20,}'
  'postgres(ql)?://[^:/[:space:]]+:[^@[:space:]]{8,}@[^[:space:]]*(supabase\.co|supabase\.com|amazonaws\.com|neon\.tech)'
)

for p in "${patterns[@]}"; do
  if printf '%s' "$content" | grep -Eq -- "$p"; then
    reason="Engineering OS bloqueou a gravação em $base: o conteúdo parece conter um segredo real (padrão: $p). Segredos ficam só em .env.local (fora do git) ou nos secrets do GitHub/provedor; no código, leia de process.env via src/env.ts."
    jq -n --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
    exit 0
  fi
done
exit 0
