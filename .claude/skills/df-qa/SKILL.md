---
name: df-qa
description: >-
  Corre una pasada de QA independiente contra los criterios de aceptación del plan — nunca contra
  el diff. Produce qa-report.md y bug-report-<n>.md por hallazgo. Úsalo cuando pidan probar,
  verificar o hacer QA de una tarea ya implementada, o confirmar que cumple sus criterios
  («pruébalo», «¿ya quedó?»).
argument-hint: "<TASK-ID>"
allowed-tools: Read, Grep, Bash, Write, AskUserQuestion
---

Invoca `qa-tester` con `docs/tasks/<TASK-ID>/plan.md`. No le pases el diff ni tu propio
razonamiento de build — su valor depende de partir solo de los criterios de aceptación.

Al terminar, si hay algún `bug-report-<n>.md`, lo reportas de vuelta al agente que implementó
(`backend-dev`/`frontend-dev`/`mobile-dev`) para que lo arregle — QA no arregla lo que encuentra.

## Lo que NO hace

- No decide si un criterio "cuenta como cumplido" sin haberlo ejecutado de verdad.
