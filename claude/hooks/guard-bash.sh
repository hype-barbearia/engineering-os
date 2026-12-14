#!/usr/bin/env bash
# Engineering OS — PreToolUse (Bash)
# Bloqueia comandos destrutivos ou perigosos antes de rodarem.
# Responde no formato JSON de PreToolUse (permissionDecision deny/ask).
set -uo pipefail

input="$(cat)"
cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty')"
[ -z "$cmd" ] && exit 0
[ -z "$cwd" ] && cwd="$PWD"

HOME_DIR="${HOME%/}"

deny() {
  jq -n --arg r "Engineering OS bloqueou este comando: $1" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}
ask() {
  jq -n --arg r "Engineering OS pede confirmação: $1" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'
  exit 0
}

# Pastas pessoais que nunca podem virar repositório nem ser apagadas em massa.
is_protected_dir() {
  local d="${1%/}"
  case "$d" in
    "$HOME_DIR"|"/"|"$HOME_DIR/Documents"|"$HOME_DIR/Desktop"|"$HOME_DIR/Downloads"|\
    "$HOME_DIR/Library"|"$HOME_DIR/Pictures"|"$HOME_DIR/Movies"|"$HOME_DIR/Music"|\
    "$HOME_DIR/.claude"|"$HOME_DIR/.ssh"|"$HOME_DIR/.config"|"$HOME_DIR/Documents/Sistemas Claude")
      return 0 ;;
  esac
  return 1
}

# Normaliza ~ e $HOME no texto do comando para facilitar as regras.
norm="$(printf '%s' "$cmd" | sed -e "s#\$HOME#$HOME_DIR#g" -e "s#\${HOME}#$HOME_DIR#g" -e "s#~/#$HOME_DIR/#g" -e "s#~\$#$HOME_DIR#g" -e "s#~ #$HOME_DIR #g")"

# 1. git init em pasta pessoal (causa do incidente de 2026-12-14).
if printf '%s' "$norm" | grep -Eq '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+init\b'; then
  target="$(printf '%s' "$norm" | sed -nE 's/.*git[[:space:]]+init[[:space:]]+(-[^[:space:]]+[[:space:]]+)*([^-;&|[:space:]][^;&|[:space:]]*).*/\2/p')"
  # Um "cd X" antes do git init muda a pasta efetiva.
  base_dir="$cwd"
  cd_target="$(printf '%s' "$norm" | sed -nE 's/.*(^|[;&|[:space:]])cd[[:space:]]+("([^"]+)"|([^;&|[:space:]]+)).*git[[:space:]]+init.*/\3\4/p')"
  if [ -n "$cd_target" ]; then
    case "$cd_target" in /*) base_dir="$cd_target" ;; *) base_dir="$cwd/$cd_target" ;; esac
  fi
  [ -z "$target" ] && target="$base_dir"
  case "$target" in /*) ;; *) target="$base_dir/$target" ;; esac
  if is_protected_dir "$target"; then
    deny "git init em pasta pessoal ($target). Crie o repositório dentro da pasta do projeto."
  fi
fi

# 2. git clean apaga arquivos não versionados sem passar pela Lixeira.
if printf '%s' "$norm" | grep -Eq '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+clean\b'; then
  deny "git clean apaga arquivos não versionados de forma irreversível. Se for mesmo necessário, o usuário roda manualmente."
fi

# 3. rm recursivo em pastas protegidas ou com alvos amplos demais.
if printf '%s' "$norm" | grep -Eq '(^|[;&|[:space:]])(sudo[[:space:]]+)?rm[[:space:]]+(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)'; then
  for tok in $(printf '%s' "$norm" | sed -E 's/.*rm[[:space:]]+//' | tr ' ' '\n' | grep -v '^-'); do
    t="${tok%/}"; t="${t%\*}"; t="${t%/}"
    [ -z "$t" ] && t="/"
    case "$t" in /*) abs="$t" ;; .|./) abs="$cwd" ;; ..|../) abs="$(dirname "$cwd")" ;; *) abs="$cwd/$t" ;; esac
    if is_protected_dir "$abs"; then
      deny "rm recursivo em pasta protegida ($abs)."
    fi
  done
  if printf '%s' "$norm" | grep -Eq 'rm[[:space:]]+-[a-zA-Z]*[rR][a-zA-Z]*[[:space:]]+(\*|\.\*|/\*)([[:space:]]|$)'; then
    deny "rm recursivo com curinga solto (*). Liste os alvos explicitamente."
  fi
fi

# 4. Banco: alterações de schema fora de migrations versionadas.
if printf '%s' "$norm" | grep -Eq 'drizzle-kit[[:space:]]+push'; then
  deny "drizzle-kit push altera o schema sem migration versionada. Use 'npm run db:generate' e 'npm run db:migrate'."
fi
if printf '%s' "$norm" | grep -Eq 'supabase[[:space:]]+db[[:space:]]+reset' && printf '%s' "$norm" | grep -Eq -- '--linked|--db-url'; then
  deny "supabase db reset em banco remoto apaga todos os dados."
fi
if printf '%s' "$norm" | grep -Eq 'supabase[[:space:]]+db[[:space:]]+push|drizzle-kit[[:space:]]+migrate.*(prod|production)|DATABASE_URL=[^[:space:]]*(supabase\.co|pooler\.supabase\.com)'; then
  ask "este comando aplica mudanças em um banco remoto. Produção só deve mudar pelo pipeline de deploy."
fi
if printf '%s' "$norm" | grep -Eiq '(drop[[:space:]]+(table|schema|database)|truncate[[:space:]]+table)' && printf '%s' "$norm" | grep -Eq 'psql|supabase|execute'; then
  ask "comando SQL destrutivo (DROP/TRUNCATE)."
fi

# 5. Git: reescrever histórico da main.
if printf '%s' "$norm" | grep -Eq 'git[[:space:]]+push.*(--force([[:space:]]|$)|[[:space:]]-f([[:space:]]|$))'; then
  deny "git push --force. Use --force-with-lease, e nunca na main."
fi
if printf '%s' "$norm" | grep -Eq 'git[[:space:]]+push.*--force-with-lease.*\b(main|master)\b'; then
  deny "push forçado na main."
fi
if printf '%s' "$norm" | grep -Eq 'git[[:space:]]+reset[[:space:]]+--hard'; then
  ask "git reset --hard descarta alterações não commitadas."
fi

# 6. Segredos: imprimir arquivos .env no terminal (exceto .env.example).
if printf '%s' "$norm" | grep -Eq '(cat|less|more|head|tail|bat|grep|awk|sed|cp|scp|curl)[^;&|]*\.env(\.[a-z]+)*([[:space:]]|$)' \
   && ! printf '%s' "$norm" | grep -Eq '\.env\.example'; then
  deny "ler ou copiar arquivos .env expõe segredos. Use .env.example como referência."
fi
if printf '%s' "$norm" | grep -Eq '(cat|less|head|tail|cp|scp)[^;&|]*(\.ssh/|\.claude\.json|\.aws/credentials)'; then
  deny "acesso a credenciais pessoais (.ssh, .claude.json, .aws)."
fi

exit 0
