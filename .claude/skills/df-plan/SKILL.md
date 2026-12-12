---
name: df-plan
description: >-
  Ingiere una tarea (pegada por default, o vía el adaptador configurado en task_sources) y delega
  en tech-planner para producir un plan verificado. No construye nada. Úsalo cuando pasen una
  tarea, historia, ticket o bug nuevo, o pidan planear, analizar o desglosar algo antes de
  programarlo («tengo esta tarea», «planea esto», «mira este bug»).
argument-hint: "<TASK-ID> [texto de la tarea pegado, o referencia si hay un adaptador activo]"
allowed-tools: Read, Grep, Glob, Write, Bash(date *), Bash(git config user.name),
  Bash(git fetch *), Bash(git checkout *), Bash(git switch *), Bash(git branch *),
  Bash(git status *), Bash(git add *), Bash(git commit *), AskUserQuestion
---

## Quién corre esta sesión

`git config user.name` contra `devflow.config.yml` → `team`. Si no matchea, pregunta cuál fila
usar — nunca adivina.

## Step 0 — sellar el reloj

`date +"%H:%M"` antes de leer nada. Ese sello es el `Start` de la fila de velocity que se abre en
el paso siguiente.

## Step 0.5 — la rama de la tarea, en el repo de workflow

**El plan no nace en la rama protegida.** Esa rama no acepta commits directos, y todo el papeleo
de la tarea se acumula en una sola rama para salir en un PR en la Fase 8 (ver
`workflow/GIT-CONVENTIONS.md` § El papeleo de una tarea se acumula).

```bash
git fetch origin
git checkout main && git pull --ff-only
git checkout -b docs/<TASK-ID>-<slug>          # si ya existe, solo te pasas a ella
```

De ahí en adelante, todo lo que esta tarea escriba en el repo de workflow vive en esa rama: el
plan, la línea de aprobación que escribe el dueño, y después la evidencia y las decisiones. **No abras el
PR aquí** — eso es la Fase 8, y con autorización explícita.

## Pasos

1. Si `$ARGUMENTS` trae el texto completo de la tarea (no solo un ID), úsalo tal cual. Si
   `$ARGUMENTS` trae solo un ID (ej. `TASK-01`, `ACME-123`), resuélvelo contra la fuente activa en
   `task_sources.default`:
   - `backlog_file` (`enabled: true`): busca en `task_sources.backlog_file.path` el encabezado
     `### <ID> — <título>` y toma esa sección completa (hasta el siguiente `###` o `##`) como
     historia + criterios de aceptación. Si el ID no aparece en el archivo, dilo explícitamente —
     no inventes contenido — y pide el texto pegado.
   - `paste`: el texto viene en `$ARGUMENTS` o se pide. Es el default y no depende de nada.
   - `jira` / `github_issues` / `notion` (`enabled: true`): tráela desde ese adaptador.
   Si no hay texto, ni un ID resoluble por la fuente activa, pregunta.
2. Invoca `tech-planner` con la tarea y el `<TASK-ID>` (si no viene, derívalo de un slug corto del
   título — nunca inventes un número de ticket que no existe).
3. Abre la fila de velocity del dev en curso (`reports/velocity/<VELOCITY_FILE>`, **append-only,
   no la leas completa**) con `Start` = el sello del paso 0 y `Status = plan-created`.
4. Comitea el plan **en la rama de la tarea** (`docs(<TASK-ID>): plan verificado en código`) —
   para que no viva solo en el árbol de trabajo. Sin push y sin PR: eso es la Fase 8.
5. Muestra el plan generado y pide: "¿los criterios de aceptación propuestos están bien, o los
   ajusto?" — si el dueño los ajusta, reescribe esa sección antes de cerrar.

## Lo que NO hace

- No construye código — eso es `/df-build`, y solo con el plan en `aprobado`.
- No aprueba el plan por su cuenta. "Se ve bien" no cuenta — solo las palabras explícitas del
  dueño cambian `Estado del plan` a `aprobado`.
