#!/usr/bin/env bash
# La mitad mecánica de /df-setup: lo que no necesita preguntarle nada a nadie.
# Es idempotente — correrlo dos veces no pisa nada de lo que ya existe.
#   bash scripts/bootstrap.sh
set -euo pipefail

if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "Esta carpeta no es un repo git todavía. Inicializándola."
  git init -q
fi

raiz="$(git rev-parse --show-toplevel)"
cd "$raiz"
. "$raiz/scripts/df-config.sh"

echo "→ Carpetas de trabajo"
mkdir -p .locks docs/tasks docs/worklog docs/CODE_STANDARDS reports/velocity reports/rework
touch .locks/.gitkeep docs/tasks/.gitkeep docs/worklog/.gitkeep

echo "→ Reportes locales (nunca se sincronizan)"
if [ ! -f reports/rework/REWORK.md ]; then
  cp templates/REWORK.md reports/rework/REWORK.md
  echo "   creado reports/rework/REWORK.md"
else
  echo "   reports/rework/REWORK.md ya existía — intacto"
fi
echo "   el VELOCITY-<persona>.md lo crea /df-setup o /df-plan desde templates/VELOCITY.md,"
echo "   uno por cada fila de team[] — a propósito: es de cada quien y vive solo en su máquina."

# El commit de arranque va ANTES de prender los hooks, y esto NO es un atajo:
# `git init` deja HEAD apuntando a una rama que todavía no existe. Si los hooks se prenden aquí,
# el primer commit sobre esa rama se niega (correcto), pero entonces la rama nunca nace — y el
# primer PR se queda sin base contra la cual abrirse. Se descubre con el repo ya a medio armar.
if ! git rev-parse HEAD >/dev/null 2>&1; then
  echo "→ Commit de arranque (antes de los hooks, para que la rama base exista)"
  git add -A
  git commit -q -m "chore: scaffold devflow workspace"
  echo "   rama base creada: $(git symbolic-ref --short HEAD)"
  echo "   de aquí en adelante, todo entra por PR"
else
  echo "→ El repo ya tiene historial — no se toca"
fi

echo "→ Hooks de git"
bash scripts/install-hooks.sh

echo "→ Verificación"
fallos=0

if git check-ignore -q reports/velocity 2>/dev/null; then
  echo "   OK  reports/ está ignorado"
else
  echo "   ✋  reports/ NO está ignorado — la velocidad de cada quien se sincronizaría a un repo"
  echo "       compartido. Revisa .gitignore antes de seguir."
  fallos=$((fallos + 1))
fi

if [ "$(git config core.hooksPath 2>/dev/null || echo '')" = ".githooks" ]; then
  echo "   OK  hooks activos (.githooks)"
else
  echo "   ✋  core.hooksPath no quedó en .githooks"
  fallos=$((fallos + 1))
fi

if command -v jq >/dev/null 2>&1; then
  echo "   OK  jq disponible (lo necesitan las compuertas del agente)"
else
  echo "   ✋  falta jq — sin él, .claude/hooks/guard-*.sh no pueden decidir y dejan pasar todo."
  echo "       macOS: brew install jq · Debian/Ubuntu: sudo apt install jq"
  fallos=$((fallos + 1))
fi

if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  echo "   OK  gh autenticado"
else
  echo "   ·   gh no está autenticado — hace falta para PRs y para /df-init. \`gh auth login\`"
fi

if grep -q '{{' devflow.config.yml 2>/dev/null; then
  echo "   ·   devflow.config.yml todavía tiene marcadores {{…}} — eso lo llena /df-setup"
fi

echo
if [ "$fallos" -eq 0 ]; then
  echo "Listo. Workspace de $(df_proyecto "$raiz") en pie."
else
  echo "Terminó con $fallos cosa(s) por arreglar — están marcadas con ✋ arriba."
  exit 1
fi
