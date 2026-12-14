#!/usr/bin/env bash
# Engineering OS — PostToolUse (Write|Edit|MultiEdit)
# Formata o arquivo editado com Prettier e roda ESLint só nele.
# Só age em projetos com .engineering-os.json (projetos antigos ficam intocados).
# Erros de lint voltam para o Claude corrigir (decision: block).
set -uo pipefail
source "$(dirname "$0")/lib.sh"

input="$(cat)"
file="$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_response.filePath // empty')"
[ -z "$file" ] || [ ! -f "$file" ] && exit 0

root="$(eos_project_root "$file")" || exit 0
bin="$root/node_modules/.bin"

case "$file" in
  */node_modules/*|*/.next/*|*/drizzle/meta/*) exit 0 ;;
esac

case "$file" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.json|*.css|*.md|*.mdx|*.yml|*.yaml)
    [ -x "$bin/prettier" ] && (cd "$root" && "$bin/prettier" --write --log-level silent "$file" >/dev/null 2>&1)
    ;;
esac

case "$file" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs)
    if [ -x "$bin/eslint" ]; then
      out="$(cd "$root" && "$bin/eslint" --no-warn-ignored --max-warnings 0 "$file" 2>&1)"
      if [ $? -ne 0 ] && [ -n "$out" ]; then
        out="$(printf '%s' "$out" | head -40)"
        jq -n --arg r "ESLint encontrou problemas em $(basename "$file"). Corrija antes de seguir:
$out" '{decision:"block",reason:$r}'
      fi
    fi
    ;;
esac
exit 0
