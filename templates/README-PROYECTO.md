# Cómo trabajamos — {{NOMBRE_DEL_PROYECTO}}

**Para:** el equipo declarado en `devflow.config.yml` → `team`. Se abre primero, cada sesión.

## 1. Quién es quién
Ver `devflow.config.yml` → `team`. La sesión te reconoce por `git config user.name`; si no
coincide exacto con tu fila, el agente pregunta antes de escribir nada a tu nombre.

## 2. El ritmo de una tarea, paso a paso
1. `/df-plan <TASK-ID>` — pega la tarea o deja que la resuelva del backlog. El plan nace
   `en revisión`, en una rama nueva de este repo.
2. 🚦 **Léelo y apruébalo** — cambia el encabezado a `aprobado`, con tus palabras. Ninguna sesión
   se auto-aprueba, y `/df-build` no arranca sin esa línea.
3. `/df-build <TASK-ID>` — corre las fases 0–7 en automático, deteniéndose en cada compuerta.
4. 🚦 Verificación en la superficie real (Fase 7) + recorrido para el dueño (Fase 7.5).
5. `/df-qa <TASK-ID>` — pasada independiente contra los criterios de aceptación. **Va aquí, antes
   del commit**, no después del merge.
6. 🚦 Commit, push, PR — con tu autorización explícita, cada vez (Fase 8).
7. `/df-review <repo> <PR>` — revisión con el plan como contexto. Con una sola persona en `team`
   corre igual y se rotula **AUTOREVISIÓN**; con dos o más, nadie revisa su propio PR.
8. Evidencia, cierre de la fila de velocity y limpieza de rama/worktree (Fases 9–11).

## 3. Cuántas tareas a la vez
Ver `devflow.config.yml` → `limits`. Sube el cupo **por evidencia** (N tareas seguidas cerradas
sin retrabajo y dentro del rango), nunca por sensación. Y la regla que sostiene todo: **si se
acumula, baja el paralelismo — nunca aflojes una compuerta.**

## 4. Git
Ver `workflow/GIT-CONVENTIONS.md`. En corto: `<type>/<TASK-ID>-<slug>` → la rama base de ese repo.

**Y ese salto siempre se da con un PR: las ramas protegidas de este repo no aceptan un commit
directo, de nadie.** Si acabas de clonar, corre una vez:

```bash
bash scripts/install-hooks.sh          # Windows: pwsh -File scripts/install-hooks.ps1
```

Sin eso, los hooks están en el repo pero apagados en tu clon.

## 5. Agregar un repo de producto
1. Clónalo dentro de esta carpeta: `git clone <url> ./<nombre>`
2. Agrégalo a `.gitignore` — **dos líneas**: `<nombre>/` y `<nombre>-*/` (los worktrees por tarea).
3. Agrégalo a `devflow.config.yml` → `repos[]` (hay un ejemplo comentado ahí mismo). El `kind`
   decide qué agente lo implementa y qué forma tiene su evidencia.
4. Corre `/df-init <nombre>` para que detecte el stack y escriba sus standards con ejemplos
   reales de ese repo.

## 6. Comandos
`/df-init` · `/df-plan` · `/df-build` · `/df-qa` · `/df-review` · `/df-security` (opcional) ·
`/df-pause` · `/df-resume` · `/df-status` · `/df-promote` (solo con `integration_branch`) ·
`/df-version` (opcional, por repo) · `/df-report`

## 7. Seguimiento
- `/df-status` — dónde estamos: tareas abiertas, ramas y worktrees vivos, PRs, locks tomados,
  cuánto paralelismo queda. No edita nada.
- `/df-report` — horas reales contra estimadas, y cuántas tareas volvieron por retrabajo.
  **Local**: solo ve los archivos de esta máquina.
- `docs/DECISIONS.md` — lo que se decidió por chat. La entrada más nueva gana sobre el plan.

## 8. Referencias
`devflow.config.yml`, `workflow/TASK-SESSION.md`, `workflow/GIT-CONVENTIONS.md`,
`workflow/EVIDENCE-SPEC.md`, `docs/DECISIONS.md`, y `devflow-maestro/` para el porqué de todo esto.
