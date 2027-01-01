#!/usr/bin/env bash
# patch-hermes.sh - install the soul set into a Hermes workspace, idempotently.
# usage: patch-hermes.sh [destination-dir]
# env:   HERMES_DIR, HERMES_PROMPT
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/soul"
SKILLS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills"
DST="${1:-${HERMES_DIR:-$HOME/.hermes}}"
PROMPT="${HERMES_PROMPT:-$DST/prompt.txt}"
MARK="# SOUL SET"

[[ -d "$SRC" ]] || { echo "no soul set at $SRC" >&2; exit 1; }

mkdir -p "$DST"
cp -f "$SRC"/*.md "$DST"/
echo "installed $(ls -1 "$SRC"/*.md | wc -l | tr -d ' ') files -> $DST"

if [[ -d "$SKILLS" ]]; then
  mkdir -p "$DST/skills"
  cp -R "$SKILLS"/. "$DST/skills"/
  echo "installed $(find "$SKILLS" -type f | wc -l | tr -d ' ') skill files -> $DST/skills"
fi

if [[ -f "$PROMPT" ]] && grep -qF "$MARK" "$PROMPT"; then
  echo "prompt already patched: $PROMPT"
else
  [[ -f "$PROMPT" ]] && cp -f "$PROMPT" "$PROMPT.bak.$(date +%s)"
  touch "$PROMPT"
  printf '\n%s\nRead BOOTSTRAP.md from %s before every session.\n' "$MARK" "$DST" >> "$PROMPT"
  echo "patched prompt: $PROMPT"
fi

grep -qF "$MARK" "$PROMPT" && echo "verify: ok"
