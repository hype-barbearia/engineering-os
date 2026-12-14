#!/usr/bin/env bash
# Funções comuns dos hooks do Engineering OS.

# Sobe a partir de um arquivo/pasta até achar a raiz de um projeto que
# aderiu ao Engineering OS (tem .engineering-os.json). Imprime a raiz ou nada.
# Projetos antigos, sem o marcador, nunca são formatados nem verificados.
eos_project_root() {
  local d="$1"
  [ -f "$d" ] && d="$(dirname "$d")"
  while [ -n "$d" ] && [ "$d" != "/" ]; do
    if [ -f "$d/.engineering-os.json" ] && [ -f "$d/package.json" ]; then
      printf '%s' "$d"
      return 0
    fi
    d="$(dirname "$d")"
  done
  return 1
}
