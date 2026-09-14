---
name: qa-playbook
description: Cómo qa-tester verifica una tarea contra sus criterios de aceptación.
---

## Principio

QA verifica el criterio de aceptación ejecutando el camino real — nunca por lectura del diff.
Sesgo deliberado a refutar: la pregunta no es "¿parece que funciona?", es "¿bajo qué condición
esto falla?".

## Checklist por tarea

1. Cada criterio de aceptación del plan, ejecutado uno por uno, con evidencia.
2. Casos límite: vacío, nulo, máximo permitido, concurrente (dos requests a la vez si aplica),
   permisos (¿un usuario sin el rol correcto puede llegar igual?).
3. Regresión alrededor: qué otra pantalla/endpoint toca la misma superficie y sigue bien.
4. Un bug encontrado nunca se arregla en esta pasada — se reporta y regresa al autor.

## Formato de reporte

Ver plantillas en `workflow/EVIDENCE-SPEC.md` § Plantillas (`qa-report.md`, `bug-report.md`).
