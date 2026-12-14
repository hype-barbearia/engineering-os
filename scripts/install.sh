#!/usr/bin/env bash
# Engineering OS — instalação no Claude Code (~/.claude).
#
# O que faz (idempotente; pode rodar de novo após `git pull`):
#   1. Backup de tudo que vai mudar em ~/.claude/backups/engineering-os-<data>/
#   2. ~/.engineering-os  → link para este repositório
#   3. ~/.claude/CLAUDE.md, skills/<nome>, agents/<nome>.md → links para claude/
#   4. Mescla hooks e permissões em ~/.claude/settings.json (preserva o que já existe)
#
# Uso: scripts/install.sh [--dry-run]
set -euo pipefail

DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
CLAUDE_DIR="$HOME/.claude"
LINK="$HOME/.engineering-os"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$CLAUDE_DIR/backups/engineering-os-$STAMP"
FRAGMENT="$REPO/claude/settings.fragment.json"
SETTINGS="$CLAUDE_DIR/settings.json"

BACKED_UP=0
say() { printf '%s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then say "  [dry-run] $*"; else "$@"; fi; }

command -v jq >/dev/null || { say "ERRO: jq não encontrado (brew install jq)."; exit 1; }
[ -f "$FRAGMENT" ] || { say "ERRO: $FRAGMENT não existe."; exit 1; }
jq -e . "$FRAGMENT" >/dev/null || { say "ERRO: fragmento de settings inválido."; exit 1; }

backup() { # move (não copia) o item para o backup, preservando o caminho relativo
  local src="$1" rel="${1#"$CLAUDE_DIR"/}"
  run mkdir -p "$BACKUP/$(dirname "$rel")"
  run mv "$src" "$BACKUP/$rel"
  BACKED_UP=1
  say "  backup: $rel"
}

link() { # link <alvo> <caminho>; não faz nada se já aponta para o alvo
  local target="$1" path="$2"
  if [ -L "$path" ] && [ "$(readlink "$path")" = "$target" ]; then
    say "  ok: ${path#"$HOME"/}"
    return
  fi
  if [ -e "$path" ] || [ -L "$path" ]; then backup "$path"; fi
  run ln -s "$target" "$path"
  say "  link: ${path#"$HOME"/} → ${target#"$HOME"/}"
}

say "Engineering OS: $REPO"
[ "$DRY" = 1 ] && say "(simulação: nada será alterado)"

# 1. ~/.engineering-os
say "1/4 Link ~/.engineering-os"
if [ -e "$LINK" ] && [ ! -L "$LINK" ]; then
  say "ERRO: $LINK existe e não é um link. Mova-o manualmente e rode de novo."
  exit 1
fi
if [ -L "$LINK" ] && [ "$(readlink "$LINK")" != "$REPO" ]; then run rm "$LINK"; fi
[ -L "$LINK" ] || run ln -s "$REPO" "$LINK"
say "  ~/.engineering-os → $REPO"

# 2. CLAUDE.md
say "2/4 CLAUDE.md global"
run mkdir -p "$CLAUDE_DIR"
link "$LINK/claude/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"

# 3. Skills e agentes
say "3/4 Skills e agentes"
run mkdir -p "$CLAUDE_DIR/skills" "$CLAUDE_DIR/agents"
for dir in "$REPO"/claude/skills/*/; do
  name="$(basename "$dir")"
  link "$LINK/claude/skills/$name" "$CLAUDE_DIR/skills/$name"
done
for file in "$REPO"/claude/agents/*.md; do
  name="$(basename "$file")"
  link "$LINK/claude/agents/$name" "$CLAUDE_DIR/agents/$name"
done

# 4. settings.json (mescla; nunca substitui)
say "4/4 Hooks e permissões em settings.json"
if [ -f "$SETTINGS" ]; then
  jq -e . "$SETTINGS" >/dev/null || { say "ERRO: $SETTINGS não é JSON válido. Corrija antes."; exit 1; }
  current="$(jq . "$SETTINGS")"
else
  current="{}"
fi
merged="$(printf '%s' "$current" | jq --slurpfile frag "$FRAGMENT" '
  reduce ($frag[0].hooks | to_entries[]) as $ev (.;
    reduce $ev.value[] as $entry (.;
      ($entry.hooks[0].command) as $cmd
      | if ([.hooks[$ev.key][]?.hooks[]?.command] | index($cmd)) != null then .
        else .hooks[$ev.key] = ((.hooks[$ev.key] // []) + [$entry]) end))
  | .permissions.deny = (((.permissions.deny // []) + $frag[0].permissions.deny) | unique)
')"

if [ "$merged" = "$current" ]; then
  say "  ok: settings.json já está atualizado"
else
  if [ -f "$SETTINGS" ]; then
    run mkdir -p "$BACKUP"
    run cp "$SETTINGS" "$BACKUP/settings.json"
    BACKED_UP=1
    say "  backup: settings.json"
  fi
  if [ "$DRY" = 1 ]; then
    say "  [dry-run] settings.json ficaria assim:"; printf '%s\n' "$merged"
  else
    tmp="$(mktemp "$CLAUDE_DIR/settings.json.XXXXXX")"
    printf '%s\n' "$merged" > "$tmp"
    jq -e . "$tmp" >/dev/null && mv "$tmp" "$SETTINGS"
    say "  settings.json atualizado (chaves existentes preservadas)"
  fi
fi

chmod +x "$REPO"/claude/hooks/*.sh "$REPO"/scripts/*.sh 2>/dev/null || true

say ""
if [ "$BACKED_UP" = 1 ]; then say "Backup em: $BACKUP"; else say "Nada precisou de backup."; fi
say "Pronto. Rode scripts/verify.sh e reinicie o Claude Code (ou abra /hooks) para carregar os hooks."
