---
name: df-report
model: haiku
description: >-
  Regenera los rollups locales (por lane/persona) a partir de los archivos de velocity, sin tocar
  los archivos fuente — son append-only. Úsalo cuando pidan métricas: velocity, horas reales
  contra estimadas, o cuántas tareas regresaron («¿cuánto me tardé?», «dame el reporte»).
argument-hint: "[nada]"
allowed-tools: Read, Bash(tail *)
---

Lee `reports/velocity/VELOCITY-*.md` con `tail`, nunca completo, y compone un resumen: horas
reales vs. estimadas por tarea, tareas por estado, y — si existe — `reports/rework/REWORK.md`
para calcular cuántas tareas volvieron después de review o QA y en qué fase se debieron cazar.
Imprime el resumen en la sesión; no escribe un archivo nuevo — los rollups son un cálculo, no una
segunda fuente de verdad.
