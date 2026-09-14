#!/usr/bin/env bash
# Enciende los hooks versionados de este workspace en esta copia del repo.
# Se corre UNA VEZ POR CLON — git no comparte `core.hooksPath` dentro del repo, así que un clon
# nuevo tiene los hooks en el árbol pero apagados hasta que alguien corre esto.
#   bash scripts/install-hooks.sh
set -euo pipefail

raiz="$(git rev-parse --show-toplevel)"
cd "$raiz"

if [ ! -d .githooks ]; then
  echo "No encuentro .githooks/ en $raiz — ¿estás parado en el repo de workflow?" >&2
  exit 1
fi

. "$raiz/scripts/df-config.sh"
ws="$(df_nombre_workspace "$raiz")"
protegidas="$(df_ramas_protegidas "$raiz" | paste -sd', ' -)"

chmod +x .githooks/* 2>/dev/null || true
git config core.hooksPath .githooks

echo "Hooks activos en $raiz → $(git config core.hooksPath)"
echo "Desde ahora, en $ws: [$protegidas] no aceptan commits ni pushes directos. Rama + PR."
