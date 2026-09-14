#!/usr/bin/env bash
# Compuerta del lado del agente: en el repo de workflow, Claude no puede comitear, mergear ni
# empujar sobre una rama protegida. Se declara en .claude/settings.json → hooks.PreToolUse (Bash).
# Los repos de producto NO pasan por aquí: cada uno tiene su propia rama de despliegue y su
# propia regla.
#
# Qué protege se lee de devflow.config.yml (`workspace_repo.git.protected_branches` y
# `allow_direct_commits`) — nunca está escrito aquí. Un hook con el nombre del proyecto o de la
# rama adentro deja de proteger en cuanto alguien renombra la carpeta o trabaja sobre `develop`.
#
# Cómo decide, y por qué así:
#
#   1. Recorta el cuerpo de los heredocs. Eso es contenido que se escribe, no algo que se ejecuta.
#   2. Parte el comando en segmentos de shell y se queda solo con los que EJECUTAN git.
#   3. De cada segmento lee el SUBCOMANDO — el primer token después de `git` que no es una
#      bandera global. No busca palabras en el texto: una rama llamada `chore/algo-commit` o un
#      mensaje que diga "arregla el push a main" no son un commit ni un push.
#   4. Sigue la rama a lo largo del comando: si un segmento anterior se pasó a otra rama, el
#      commit de después se juzga contra ESA rama, no contra la de antes. Sin eso,
#      `git checkout <rama> && git commit` —la forma que la propia doc sugiere— quedaba negada.
#   5. Reconoce el repo por su `.git` de verdad, no por el nombre de la carpeta. Una copia de
#      trabajo (`git worktree`) puede llamarse `<workspace>-cualquier-cosa` y sigue siendo el
#      mismo repo: con el nombre como criterio, esa copia quedaba sin proteger.
#   6. Sigue también la carpeta: un `cd` dentro del comando mueve los segmentos que vienen
#      después, así que se juzgan contra ese repo y esa rama, no contra los de la sesión.
#
# La precisión no es cosmética: una regla que estorba en lo cotidiano se acaba apagando, y una
# apagada no protege nada. Cada uno de esos seis puntos se pagó con un falso positivo real.
#
# Requiere `jq` (viene en el contrato de entrada/salida de los hooks de Claude Code).
set -uo pipefail

entrada="$(cat)"
cmd="$(printf '%s' "$entrada" | jq -r '.tool_input.command // empty' 2>/dev/null || echo '')"
[ -n "$cmd" ] || exit 0
printf '%s' "$cmd" | grep -q '\bgit\b' || exit 0      # salida rápida

aqui="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." 2>/dev/null && pwd)"
[ -n "$aqui" ] || exit 0
# shellcheck source=../../scripts/df-config.sh
. "$aqui/scripts/df-config.sh" 2>/dev/null || exit 0

raiz_ws="$(df_raiz "$aqui")"
[ -n "$raiz_ws" ] || exit 0

# La regla se puede apagar en la config — decisión declarada, no un olvido.
[ "$(df_cfg_valor allow_direct_commits "$raiz_ws")" = "true" ] && exit 0

WS="$(df_nombre_workspace "$raiz_ws")"
PROTEGIDAS="$(df_ramas_protegidas "$raiz_ws")"
VER_REGLA="Regla: workflow/GIT-CONVENTIONS.md § El repo de workflow va por PR."

negar() {  # $1 = motivo que ve la sesión
  jq -n --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

rama_protegida() {  # $1 = nombre de rama
  [ -n "${1:-}" ] || return 1
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    [ "$1" = "$p" ] && return 0
  done <<< "$PROTEGIDAS"
  return 1
}

# --- 1. Fuera el cuerpo de los heredocs -----------------------------------------------------
limpio=""
terminador=""
while IFS= read -r linea; do
  if [ -n "$terminador" ]; then
    [ "$(printf '%s' "$linea" | tr -d '[:space:]')" = "$terminador" ] && terminador=""
    continue
  fi
  abre="$(printf '%s' "$linea" | sed -nE "s/.*<<-?[[:space:]]*['\"]?([A-Za-z_][A-Za-z0-9_]*)['\"]?.*/\1/p" | head -1)"
  if [ -n "$abre" ]; then
    terminador="$abre"
    linea="$(printf '%s' "$linea" | sed -E "s/<<-?[[:space:]]*['\"]?[A-Za-z_][A-Za-z0-9_]*['\"]?.*$//")"
  fi
  limpio="$limpio$linea
"
done <<< "$cmd"

# --- 2. Segmentos de shell ------------------------------------------------------------------
segmentos="$(printf '%s' "$limpio" | sed -E 's/\|\|/\n/g; s/&&/\n/g; s/\|/\n/g; s/;/\n/g')"

cwd_sesion="$(printf '%s' "$entrada" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$cwd_sesion" ] || cwd_sesion="$PWD"

# El primer token después de `git` que no es bandera global. `-C`, `-c`, `--git-dir`,
# `--work-tree`, `--namespace` y `--exec-path` se llevan su propio valor, así que se salta el par.
subcomando() {
  printf '%s' "$1" | awk '{
    for (i = 1; i <= NF; i++) {
      if ($i == "git") { i++; break }
    }
    for (; i <= NF; i++) {
      if ($i == "-C" || $i == "-c" || $i == "--git-dir" || $i == "--work-tree" ||
          $i == "--namespace" || $i == "--exec-path") { i++; continue }
      if (substr($i, 1, 1) == "-") continue
      print $i; exit
    }
  }'
}

# Las piezas de un push: si borra, el remoto y el refspec. Devuelve "borra<TAB>remoto<TAB>ref".
push_partes() {
  printf '%s' "$1" | awk '{
    v = 0; borra = 0; n = 0; remoto = ""; ref = ""
    for (i = 1; i <= NF; i++) {
      if (!v) { if ($i == "push") v = 1; continue }
      if ($i == "--delete" || $i == "-d") { borra = 1; continue }
      if (substr($i, 1, 1) == "-") continue
      n++
      if (n == 1) remoto = $i; else if (n == 2) ref = $i
    }
    print borra "\t" remoto "\t" ref
  }'
}

# ¿Este refspec apunta a una rama protegida? Cubre `main`, `refs/heads/main`, `HEAD:main` y el
# borrado `:main` — para cada rama de la lista, no solo para una escrita a mano.
ref_protegida() {
  local ref="$1" p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$ref" in
      "$p"|"refs/heads/$p"|*:"$p"|*:"refs/heads/$p") return 0 ;;
    esac
  done <<< "$PROTEGIDAS"
  return 1
}

# El destino de un checkout/switch: primer token después del verbo que no es bandera. Se corta
# en `--`, porque de ahí en adelante son rutas (`git checkout -- .` no cambia de rama).
destino_rama() {
  printf '%s' "$1" | awk '{
    v = 0
    for (i = 1; i <= NF; i++) {
      if (!v) { if ($i == "checkout" || $i == "switch") v = 1; continue }
      if ($i == "--") exit
      if (substr($i, 1, 1) == "-") continue
      print $i; exit
    }
  }'
}

# El `.git` de verdad de una carpeta. Para una copia de trabajo (`git worktree`) devuelve el del
# repo original, que es lo que las hace reconocibles: la carpeta puede llamarse como sea.
git_comun() {  # $1 = carpeta
  local d
  d="$(git -C "$1" rev-parse --git-common-dir 2>/dev/null)" || return 1
  [ -n "$d" ] || return 1
  case "$d" in
    /*) printf '%s\n' "$d" ;;
    *)  ( cd "$1" 2>/dev/null && cd "$d" 2>/dev/null && pwd ) ;;
  esac
}

# El repo que esta compuerta protege es el suyo: el script vive en <repo>/.claude/hooks/.
repo_protegido="$(git_comun "$aqui" || echo '')"

# --- 3. Un segmento a la vez, siguiendo la carpeta y la rama --------------------------------
dir_actual="$cwd_sesion"   # un `cd` dentro del comando mueve los segmentos que vienen después
dir_resuelto=""            # la carpeta cuya rama ya está en caché
rama_al_momento=""
raiz_repo=""

while IFS= read -r seg; do
  seg="$(printf '%s' "$seg" | sed -E 's/^[[:space:]]*//; s/[[:space:]]*$//')"

  # ¿El comando se muda de carpeta? Lo que siga corre allá, no donde arrancó la sesión.
  if printf '%s' "$seg" | grep -qE '^cd([[:space:]]|$)'; then
    destino_cd="$(printf '%s' "$seg" | awk '{print $2}')"
    if [ -n "$destino_cd" ]; then
      case "$destino_cd" in
        /*) dir_actual="$destino_cd" ;;
        *)  dir_actual="$dir_actual/$destino_cd" ;;
      esac
    fi
    continue
  fi

  printf '%s' "$seg" | grep -qE '^(sudo[[:space:]]+|command[[:space:]]+)*git([[:space:]]|$)' || continue

  # Sobre qué repo actúa: `git -C <ruta>` gana sobre la carpeta en curso.
  dir="$dir_actual"
  ruta_c="$(printf '%s' "$seg" | sed -nE 's/.*[[:space:]]-C[[:space:]]+([^[:space:]]+).*/\1/p' | head -1)"
  [ -n "$ruta_c" ] && dir="$ruta_c"
  raiz="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || echo '')"
  [ -n "$raiz" ] || continue

  # ¿Es el repo protegido? Se compara el `.git` de verdad, NO el nombre de la carpeta: una copia
  # de trabajo llamada `<workspace>-lo-que-sea` es el mismo repo y tiene que quedar cubierta.
  [ -n "$repo_protegido" ] || continue
  [ "$(git_comun "$dir" || echo '')" = "$repo_protegido" ] || continue   # otro repo: su regla

  # La rama se lee de la carpeta en curso, y se vuelve a leer si el comando se mudó.
  if [ "$dir_resuelto" != "$raiz" ]; then
    dir_resuelto="$raiz"
    raiz_repo="$raiz"
    rama_al_momento="$(git -C "$raiz" symbolic-ref --quiet --short HEAD 2>/dev/null || echo '')"
  fi

  sub="$(subcomando "$seg")"
  # Un mensaje o un nombre de rama no son banderas: se saca el texto entrecomillado antes de
  # buscar `--no-verify` o el destino de un push.
  args="$(printf '%s' "$seg" | sed -E "s/'[^']*'/''/g; s/\"[^\"]*\"/\"\"/g")"

  case "$sub" in
    checkout|switch)
      destino="$(destino_rama "$seg")"
      [ -n "$destino" ] || continue
      # Solo cuenta como cambio de rama si crea una (-b/-B/-c/-C) o si la rama ya existe;
      # si no, era una ruta y la rama sigue siendo la misma.
      if printf '%s' "$args" | grep -qE '[[:space:]]-(b|B|c|C)([[:space:]]|$)' || \
         git -C "$raiz_repo" rev-parse --verify --quiet "refs/heads/$destino" >/dev/null 2>&1; then
        rama_al_momento="$destino"
      fi
      continue
      ;;

    commit|merge|cherry-pick|revert|am)
      if [ "$sub" = "commit" ] && printf '%s' "$args" | grep -qE -- '(--no-verify|[[:space:]]-n([[:space:]]|$))'; then
        negar "$WS: --no-verify no va en este repo — es justo el atajo que la regla cierra. Una rama protegida solo avanza mergeando un PR. $VER_REGLA"
      fi
      if rama_protegida "$rama_al_momento"; then
        negar "$WS: \`git $sub\` sobre '$rama_al_momento', y esa rama no acepta commits, merges ni nada directo. Crea la rama (\`git checkout -b <type>/<TASK-ID>-<slug>\`), trabaja ahí y abre el PR con \`gh pr create --base $rama_al_momento\`. $VER_REGLA"
      fi
      ;;

    push)
      if printf '%s' "$args" | grep -qE -- '--no-verify'; then
        negar "$WS: --no-verify no va en este repo — es justo el atajo que la regla cierra. Una rama protegida solo avanza mergeando un PR. $VER_REGLA"
      fi
      # `--all` y `--mirror` empujan todas las ramas, y las protegidas van entre ellas.
      if printf '%s' "$args" | grep -qE -- '(--all|--mirror)([[:space:]]|$)'; then
        negar "$WS: un push \`--all\`/\`--mirror\` se lleva las ramas protegidas con todo lo demás. Empuja tu rama por su nombre. $VER_REGLA"
      fi

      # Lo que decide es el DESTINO del push, no la rama donde estés parado. Un
      # `git push origin --delete <rama>` o un `git push origin <otra-rama>` no escriben en una
      # rama protegida aunque los corras parado en ella — y borrar una rama ya mergeada es parte
      # del cierre normal (`git.delete_branch_on_merge: true`).
      partes="$(push_partes "$args")"
      borra="$(printf '%s' "$partes" | cut -f1)"
      remoto="$(printf '%s' "$partes" | cut -f2)"
      ref="$(printf '%s' "$partes" | cut -f3)"

      if [ "$borra" = "1" ]; then
        objetivo="$ref"; [ -n "$objetivo" ] || objetivo="$remoto"
        ref_protegida "$objetivo" && \
          negar "$WS: una rama protegida no se borra. $VER_REGLA"
      elif [ -n "$ref" ]; then
        ref_protegida "$ref" && \
          negar "$WS: nada se empuja a una rama protegida. Empuja tu rama de tarea y abre el PR con \`gh pr create --base <rama-protegida>\`. $VER_REGLA"
      elif rama_protegida "$rama_al_momento"; then
        # Sin destino explícito, el push manda la rama en la que estás.
        negar "$WS: estás en '$rama_al_momento' y el push no nombra otro destino, así que va ahí. Empuja tu rama de tarea. $VER_REGLA"
      fi
      ;;
  esac
done <<< "$segmentos"

exit 0
