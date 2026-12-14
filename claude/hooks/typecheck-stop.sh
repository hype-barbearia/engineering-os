#!/usr/bin/env bash
# Engineering OS — Stop
# Ao terminar uma resposta, roda o typecheck se houve mudança em TypeScript.
# Só em projetos com .engineering-os.json. Se falhar, o Claude continua para corrigir.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

input="$(cat)"
[ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false')" = "true" ] && exit 0
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty')"
[ -z "$cwd" ] && cwd="$PWD"

root="$(eos_project_root "$cwd")" || exit 0
[ -x "$root/node_modules/.bin/tsc" ] || exit 0

# Só roda se há arquivos .ts/.tsx alterados (não commitados) no projeto.
changed="$(git -C "$root" status --porcelain -- '*.ts' '*.tsx' 2>/dev/null | head -1)"
[ -z "$changed" ] && exit 0

# Projetos Next: gera os tipos de rota (LayoutProps, PageProps) antes, senão o tsc acusa falso erro.
if [ -x "$root/node_modules/.bin/next" ]; then
  (cd "$root" && node_modules/.bin/next typegen >/dev/null 2>&1) || true
fi
out="$(cd "$root" && node_modules/.bin/tsc --noEmit --pretty false 2>&1 || true)"
if printf '%s' "$out" | grep -q 'error TS'; then
  out="$(printf '%s' "$out" | grep 'error TS' | head -30)"
  jq -n --arg r "Typecheck falhou. Corrija estes erros antes de encerrar:
$out" '{decision:"block",reason:$r}'
fi
exit 0
