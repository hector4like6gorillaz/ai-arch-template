#!/usr/bin/env bash
# Lectura mínima de devflow.config.yml para los hooks y los scripts.
#
# Por qué existe: los hooks del template no pueden traer el nombre del workspace ni la rama
# protegida escritos a mano — el proyecto se renombra al instanciarlo, y una regla que apunta al
# nombre viejo no protege nada. Aquí se leen de la config, que es la única fuente de verdad.
#
# NO es un parser de YAML. Lee claves escalares simples y listas en línea (`[a, b]`), que es
# exactamente lo que estas claves son. Si alguna vez una de ellas necesita una estructura más
# rica, esto se cambia por `yq` — no se le agregan casos especiales.
#
# Se usa con `source`, nunca se ejecuta directo.

# La raíz del repo de workflow a partir de una carpeta cualquiera.
df_raiz() {
  git -C "${1:-$PWD}" rev-parse --show-toplevel 2>/dev/null
}

# df_cfg_valor <clave> <raíz>  → el primer valor escalar de esa clave, sin comillas.
# Devuelve vacío si el archivo o la clave no están: quien llama decide el default.
df_cfg_valor() {
  local clave="$1" raiz="${2:-}" archivo
  archivo="${raiz}/devflow.config.yml"
  [ -f "$archivo" ] || return 0
  awk -v k="$clave" '
    {
      linea = $0
      sub(/[[:space:]]*#.*$/, "", linea)          # fuera el comentario de la línea
    }
    linea ~ ("^[[:space:]]*" k ":") {
      sub("^[[:space:]]*" k ":[[:space:]]*", "", linea)
      gsub(/^["\047]|["\047]$/, "", linea)        # fuera las comillas
      gsub(/[[:space:]]+$/, "", linea)
      if (linea != "") { print linea; exit }
    }' "$archivo"
}

# df_cfg_lista <clave> <raíz>  → los elementos de una lista en línea `[a, b]`, uno por línea.
df_cfg_lista() {
  local crudo
  crudo="$(df_cfg_valor "$1" "${2:-}")"
  [ -n "$crudo" ] || return 0
  printf '%s' "$crudo" \
    | sed -E 's/^\[//; s/\]$//' \
    | tr ',' '\n' \
    | sed -E 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^["\047]//; s/["\047]$//' \
    | grep -v '^$' || true
}

# Las ramas que no aceptan commit ni push directo. Default: main.
df_ramas_protegidas() {
  local lista
  lista="$(df_cfg_lista protected_branches "${1:-}")"
  [ -n "$lista" ] && printf '%s\n' "$lista" || printf 'main\n'
}

# El nombre del workspace, para los mensajes. Es el nombre de la CARPETA a propósito, no una
# clave de la config: al instanciar el template lo primero que se renombra es la carpeta, y así el
# mensaje del hook dice el nombre real desde el minuto uno, sin depender de que alguien
# sincronizara la config. (`project.name` y `workspace_repo.name` son para los reportes.)
df_nombre_workspace() {
  basename "${1:-$PWD}"
}

# El nombre del proyecto, en UN solo lugar y con una sola precedencia:
#
#   1. $DEVFLOW_PROJECT_NAME   — override por variable de entorno, para una corrida puntual
#   2. devflow.config.yml → project.name
#   3. el nombre de la carpeta — el default honesto mientras nadie haya instanciado nada
#
# La razón de que exista el paso 1: el mismo workspace se puede abrir apuntando a otro proyecto
# (una demo, un fork, una prueba) sin editar la config ni ensuciar el diff.
df_proyecto() {
  local raiz="${1:-$PWD}" nombre
  if [ -n "${DEVFLOW_PROJECT_NAME:-}" ]; then
    printf '%s\n' "$DEVFLOW_PROJECT_NAME"; return 0
  fi
  nombre="$(df_cfg_valor name "$raiz")"     # `project:` es el primer bloque del archivo
  case "$nombre" in
    ''|'{{'*) nombre="$(basename "$raiz")" ;;
  esac
  printf '%s\n' "$nombre"
}
