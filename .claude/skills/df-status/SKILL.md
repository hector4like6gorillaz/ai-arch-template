---
name: df-status
model: haiku
description: >-
  Estado de solo lectura — tareas abiertas, ramas/worktrees vivos, PRs pendientes, y cuánto
  paralelismo hay disponible según los límites configurados. Úsalo cuando pregunten cómo va todo:
  qué tareas, ramas, worktrees o PRs están abiertos, o si hay cupo para otra tarea («¿cómo
  vamos?», «¿qué tengo abierto?»).
argument-hint: "[nada]"
allowed-tools: Read, Glob, Bash(git worktree list), Bash(git branch *), Bash(gh pr list *), Bash(cat .locks/*)
---

## Qué hace

1. Lista `docs/tasks/*/plan.md` y su `Estado del plan`, y `docs/tasks/*/resume.md` si alguno está
   pausado.
2. `git worktree list` + rama activa y `git status -s` por worktree.
3. `gh pr list --repo <remoto>` **por cada repo del workspace** (los de `repos[]` y el de
   workflow), contra la rama de integración/principal que cada uno tenga configurada. Un
   `gh pr list` sin `--repo` resuelve por el directorio donde quedó parada la sesión y reporta
   un solo repo como si fueran todos.
4. Lee `.locks/*` — qué recurso está tomado, por quién y desde cuándo.
5. **Filas de velocity abiertas contra PRs ya mergeados**: cruza los `Status` en curso de
   `reports/velocity/*` (sin `End`) contra `gh pr list --state merged`. Una fila abierta cuyo PR ya
   está mergeado se reporta en **Esperándome a mí**, con el commit de merge y su hora — es el `End`
   que le falta. Ver `workflow/TASK-SESSION.md` § Fase 10.
6. **Mocks sin dueño**, si algún repo los usa: `grep -rn "MOCK:" <repo>` y separa los que traen
   `<TASK-ID>` de los que dicen `sin dueño`. Los segundos son deuda invisible — ver
   `frontend-standards` N8.
7. **Chequeo de paralelismo**: cuántas tareas tiene abiertas cada persona vs.
   `limits.max_parallel_tasks_per_dev`, y cuántos PRs abiertos vs. `max_open_prs_per_dev`. Si
   alguien está sobre el límite, lo dice explícito: *"la respuesta es bajar el paralelismo, nunca
   aflojar una compuerta"*.

## Salida

Secciones fijas: **Dónde estamos** · **Tablero de tareas** · **Esperándome a mí** · **Bloqueos** ·
**Siguiente acción** · **Paralelismo**.

## Lo que NO hace

- No edita ningún archivo — es puramente informativo.
