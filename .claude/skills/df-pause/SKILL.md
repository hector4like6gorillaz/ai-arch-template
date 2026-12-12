---
name: df-pause
description: >-
  Pausa una tarea en curso — cierra la fila de velocity como partial, resuelve el WIP, suelta los
  locks tomados, y guarda + emite un handoff de resume. Úsalo cuando digan que dejan la tarea para
  después o pidan guardar dónde quedaron («ya me voy», «lo dejamos aquí», «pausa esto»).
argument-hint: "[TASK-ID] [notas de dónde quedaste]"
allowed-tools: Read, Edit, Write, Bash(git *), Bash(date *), Bash(cat .locks/*), Bash(rm .locks/*), AskUserQuestion
---

## Inferencia primero

Un `/df-pause` sin argumentos es la norma: infiere el `<TASK-ID>` de la rama/worktree actual, la
hora de inicio de la fila abierta de velocity, y la fase alcanzada. Los argumentos son overrides,
no requisitos.

## Pasos

1. **Cerrar velocity**: `date +"%H:%M"` como `End`, `Hours = End − Start` a 2 decimales (si la
   ventana cruza la comida, ~13:00–14:00, pregunta — no asumas), `Status = partial` (o
   `investigation`/`blocked` según corresponda), edita la fila **in place**, nunca reescribe el
   archivo entero.
2. **WIP**: `AskUserQuestion` con tres opciones — commit `wip: <TASK-ID> <dónde quedó>`, `git
   stash` con mensaje descriptivo, o dejar el árbol sucio tal cual (válido en un worktree propio).
3. **Soltar locks**: por cada entrada de `.locks/` que tomaste para esta tarea, `cat` para
   confirmar que es tuya, luego `rm`. La pausa no apaga ningún dispositivo ni servicio —
   solo libera el turno.
4. **Emitir y guardar el resume**: escribe `docs/tasks/<TASK-ID>/resume.md` con la fase alcanzada,
   el estado del WIP, los locks que tenías, y qué falta — e imprímelo también en la sesión.

## Lo que NO hace

- No re-planea ni re-implementa nada — solo cierra limpio.
- No apaga dispositivos ni servicios de otras tareas.
