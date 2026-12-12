---
name: df-promote
description: >-
  Solo si git.integration_branch está configurado. Lado autor del único salto con segundo revisor:
  rama personal → rama de integración. Úsalo cuando pidan promover o subir la rama personal a la
  rama de integración («súbelo a develop», «promueve mis cambios»).
argument-hint: "[notas]"
allowed-tools: Read, Grep, Bash(git *), Bash(gh pr *), AskUserQuestion
---

Si `devflow.config.yml` → `git.integration_branch` es `null`, lo dices y te detienes — este
comando no aplica a un flujo de rama única.

## Pasos

1. `git log --oneline origin/<integration_branch>..origin/<personal_branch>` — ese log **es** el
   bloque a promover; una tarea, un commit.
2. Filtra por tareas con `Status: done` en velocity y sin bloqueos pendientes.
3. Verifica frescura: `git merge-base --is-ancestor` antes de armar el PR, para no promover sobre
   una base vieja.
4. Redacta el cuerpo del PR: una sección por tarea, criterios de aceptación cubiertos, evidencia
   enlazada — nada que critique código existente del repo de producto.
5. **Se detiene y pregunta** antes de `gh pr create` — mostrando el cuerpo y el destino.

## Lo que NO hace

- No mergea su propio PR de promoción.
