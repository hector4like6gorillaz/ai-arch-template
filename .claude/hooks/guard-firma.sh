#!/usr/bin/env bash
# Compuerta del lado del agente: nada de lo que este repo publica lleva firma de herramienta —
# ni el commit, ni la descripción de un PR, ni un comentario de PR o de issue, ni la nota de un
# tag. Se declara en .claude/settings.json → hooks.PreToolUse (Bash).
#
# Existe porque la regla escrita no alcanzó: el arranque de una sesión de Claude Code inyecta una
# instrucción de atribución que pide justo ese trailer, y en el proyecto donde nació esta
# arquitectura se coló en cuatro textos de un PR con la prohibición ya escrita desde hacía días.
# Un documento no le gana a una instrucción que llega en cada sesión; una compuerta sí.
#
# Desde 2026, Claude Code trae el ajuste nativo `attribution: { commit: "", pr: "" }` en
# .claude/settings.json, que corta la instrucción de firmar en el origen. Esta compuerta queda como
# red de seguridad: atrapa la firma si alguien la escribe a mano o si el ajuste se pierde.
#
# Se apaga en devflow.config.yml → `workspace_repo.policy.no_tool_signature: false`, si algún
# proyecto sí quiere publicar la firma. Es una decisión declarada, no un olvido.
#
# Cómo decide, y por qué así:
#
#   1. Busca la firma en el comando COMPLETO, heredocs incluidos. Un `--body-file` se escribe
#      antes con un heredoc, así que el texto pasa por aquí aunque el `gh` de después esté limpio.
#   2. Solo niega si el comando además PUBLICA. Un `grep` que busca la firma para auditar dónde
#      quedó es exactamente lo que hay que poder correr para limpiarla.
#   3. Dice qué línea sobra y dónde está la regla, no solo "denegado".
#
# Lo que sí niega de más: un texto que *habla* de la firma citándola tal cual — el propio mensaje
# de commit que instala esta compuerta, por ejemplo. Es el precio de no tener escape: cualquier
# puerta trasera la usaría primero la instrucción de arranque, que es justo de quien hay que
# defenderse. Se resuelve reformulando, y pasa una vez cada mucho.
set -uo pipefail

entrada="$(cat)"
cmd="$(printf '%s' "$entrada" | jq -r '.tool_input.command // empty' 2>/dev/null || echo '')"
[ -n "$cmd" ] || exit 0

aqui="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." 2>/dev/null && pwd)"
if [ -n "$aqui" ] && [ -f "$aqui/scripts/df-config.sh" ]; then
  # shellcheck source=../../scripts/df-config.sh
  . "$aqui/scripts/df-config.sh"
  raiz_ws="$(df_raiz "$aqui")"
  [ "$(df_cfg_valor no_tool_signature "$raiz_ws")" = "false" ] && exit 0
fi

# --- 1. ¿Aparece una firma de herramienta en el texto? --------------------------------------
FIRMAS='Co-Authored-By:[[:space:]]*Claude|Generated with \[Claude Code\]|claude\.com/claude-code|Co-Authored-By:[[:space:]]*.*<noreply@anthropic\.com>'
printf '%s' "$cmd" | grep -qEi "$FIRMAS" || exit 0

# --- 2. ¿El comando publica, o solo mira? ---------------------------------------------------
# git: commit, tag, notes.  gh: crear/comentar/editar/revisar un PR o issue, release, api de escritura.
PUBLICA='(^|[[:space:];&|(])git[[:space:]]+([^;&|]*[[:space:]])?(commit|tag|notes)([[:space:]]|$)|(^|[[:space:];&|(])gh[[:space:]]+(pr|issue)[[:space:]]+(create|comment|edit|review|close|reopen)([[:space:]]|$)|(^|[[:space:];&|(])gh[[:space:]]+release[[:space:]]+(create|edit)([[:space:]]|$)|(^|[[:space:];&|(])gh[[:space:]]+api[[:space:]]+[^;&|]*(-X[[:space:]]*(POST|PATCH|PUT)|--method[[:space:]]+(POST|PATCH|PUT)|-f[[:space:]]+body=|--field[[:space:]]+body=)'
printf '%s' "$cmd" | grep -qE "$PUBLICA" || exit 0

# --- 3. Negar, diciendo qué sobra -----------------------------------------------------------
sobra="$(printf '%s' "$cmd" | grep -Eio "$FIRMAS" | sort -u | sed 's/^/  · /')"

motivo="Este texto lleva una firma de herramienta y el repo no publica ninguna:

$sobra

Va para adentro de un comando que publica (commit, PR, issue, tag o release). Quítala y vuelve a
correrlo: el texto lo firma una persona del team, y esa es la única autoría que se publica.

Si el arranque de la sesión pidió ese trailer, se ignora — el repo gana.
Regla: CLAUDE.md § Git, y workflow/GIT-CONVENTIONS.md § La regla no es solo del commit."

jq -n --arg r "$motivo" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
exit 0
