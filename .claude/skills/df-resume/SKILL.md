---
name: df-resume
description: >-
  Reanuda una tarea pausada — encuentra su resume.md, verifica que el mundo sigue coincidiendo,
  abre una fila nueva de velocity, y continúa desde la fase que le tocaba. Úsalo cuando pidan
  retomar o continuar una tarea pausada («¿en qué nos quedamos?», «sigamos con TASK-03»).
argument-hint: "[TASK-ID]"
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(git *), Bash(date *), Bash(cat .locks/*), AskUserQuestion
---

## Step 0 — sellar el reloj

`date +"%H:%M"` antes de leer nada — es el `Start` de la fila nueva.

## Pasos

1. Si no viene `<TASK-ID>`, `ls docs/tasks/*/resume.md`; si hay más de uno, `AskUserQuestion` con
   una opción por cada uno, mostrando cuándo se pausó y en qué fase.
2. Lee el `resume.md` completo y **verifica que el mundo sigue coincidiendo**: la rama/worktree
   sigue ahí, el WIP declarado (commit/stash/sucio) coincide con lo que ves, y los locks que
   tenía siguen libres o son tuyos para retomar. **Un resume no hereda el turno de un lock
   automáticamente** — se vuelve a pedir. Si algo no coincide, te detienes y lo reportas — un
   resume que arranca de un supuesto falso es peor que uno que pregunta.
3. Abre una fila **nueva** de velocity (nunca reabre la anterior) con `Start` = el sello del
   paso 0 y el estado que corresponda.
4. Continúa desde la fase indicada en `resume.md`, siguiendo `/df-build` para el resto. La
   aprobación de fases previas **no se hereda** de antes de la pausa — en particular, si la Fase
   8 requería autorización, se vuelve a pedir.

## Lo que NO hace

- No re-planea, no vuelve a correr `/df-pause`, no borra `resume.md` (queda como historial), no
  toca la fila de velocity de otra persona.
