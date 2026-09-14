<!-- Flow: workflow/TASK-SESSION.md · Rules: .claude/skills/*-standards -->
<!-- Status: done | partial | investigation | blocked | plan-created | plan-approved | pr-open -->

# Velocity — {{Nombre visible}}

## Cómo se llena

- **Una fila por sesión.** Nunca se pliega una ventana de trabajo en la fila de otra sesión.
- `Inicio` se sella en Fase 0 **antes de leer nada**; `Fin` y `Horas` en Fase 10. Investigar la
  tarea ya son minutos facturables.
- `Horas` es **tiempo trabajado**, a 2 decimales — nunca el reloj de pared entre `Inicio` y `Fin`.
  Si nadie sabe cuánto fue, **se pregunta** (ver `workflow/TASK-SESSION.md` § Fase 10).
- **`Horas` con `~` delante es un real APROXIMADO y reconciliado**, no medido. Lo da el dueño
  cuando el trabajo pasó por varias vueltas y nadie llevó el cronómetro. Se distingue a propósito
  del `Est.` (la estimación del plan) y de un real medido, que va sin `~`. Un aproximado sirve
  para comparar contra la estimación; lo que no se puede es presentarlo como cronometrado.
- `Est.` es el rango del plan y **nunca cambia**. La brecha contra el real es el propósito de este
  archivo — si la estimación se edita para que cuadre, el archivo deja de servir para nada.
- **El merge cierra la fila, en el mismo momento en que se confirma.** Una fila en curso cuyo PR
  ya está mergeado es un defecto del registro, no un pendiente menor: `/df-report` compara mal.
- Trabajo que no es una tarea del backlog va con `Tarea = —`.
- **Append-only, y solo vive en esta máquina**: `reports/` está en `.gitignore` por contrato. Tu
  velocidad no llega a los reportes de nadie más, y eso es a propósito.

## Register

| Fecha | Inicio | Fin | Horas | Tarea | Repo | Est. (h) | Criterios | Descripción | Commits/PR | Estado |
|---|---|---|---|---|---|---|---|---|---|---|
