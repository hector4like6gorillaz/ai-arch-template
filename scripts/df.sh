#!/usr/bin/env bash
# Helpers de DevFlow — equivalentes, no traducción línea a línea de df.ps1.
set -euo pipefail

lock_take() {  # $1 = nombre del recurso, $2 = "<TASK-ID> · <fase>"
  local name="$1" label="$2"
  if [ -f ".locks/$name" ]; then
    echo "Tomado: $(cat ".locks/$name")"; return 1
  fi
  ( set -C; echo "$label · $(date '+%H:%M')" > ".locks/$name" ) || { echo "Colisión al tomar el lock"; return 1; }
}

lock_release() {  # $1 = nombre del recurso
  rm -f ".locks/$1"
}

worktree_new() {  # $1 = repo, $2 = TASK-ID, $3 = slug, $4 = rama-base
  local repo="$1" task="$2" slug="$3" base="$4"
  git -C "$repo" fetch origin
  git -C "$repo" checkout "$base" && git -C "$repo" pull --ff-only
  git -C "$repo" worktree add -b "fix/${task}-${slug}" "../${repo}-${task}" "$base"
}
