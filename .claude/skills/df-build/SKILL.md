---
name: df-build
description: >-
  Ejecuta las fases del motor (workflow/TASK-SESSION.md) para un plan ya aprobado, despachando al
  agente que corresponda según el kind de cada repo tocado. Se detiene si el plan no dice
  `aprobado`. Úsalo cuando pidan implementar, programar o arrancar una tarea cuyo plan ya está
  aprobado («dale», «ya constrúyelo», «arranca con TASK-01»).
argument-hint: "<TASK-ID> [primary|worktree]"
allowed-tools: Read, Grep, Glob, Write, Edit, Bash, AskUserQuestion
---

## Quién corre esta sesión

Igual que `/df-plan`: identidad por `git config user.name` contra `team`.

## Step 0 — sellar el reloj

`date +"%H:%M"`. Si vienes de `/df-plan` en la misma sesión, no se re-sella salvo que hayan
pasado más de 20 minutos.

## Antes de nada: el gate del plan

Lee `docs/tasks/<TASK-ID>/plan.md` **parado en la rama de la tarea** (`docs/<TASK-ID>-<slug>`,
la que creó `/df-plan`): el plan y su línea de aprobación viven ahí, no en `main`. Si el archivo no
aparece en el árbol, no es que no exista — estás en la rama equivocada; pásate a la de la tarea.

**Arranca solo si esa línea dice `Estado del plan: **aprobado**`.** Cualquier otra cosa —`en
revisión`, una redacción que nadie previó, la línea ausente, o el archivo sin esa línea— **te
detienes aquí** y lo reportas. No hay excepción para "el plan se ve simple".

**Es lista blanca a propósito, y esta compuerta ya se salvó por poco una vez.** Antes decía *"si
sigue en `en revisión`, te detienes"* — o sea, buscaba la cadena exacta de un estado **no**
aprobado. Un plan real salió diciendo `pendiente de aprobación`: el planeador escribió su propia
redacción, consistente dentro del archivo pero distinta de su plantilla, y con la regla vieja
**una lectura literal no coincidía y habría dejado pasar el build**. Se detuvo porque la sesión
leyó el significado, y eso es suerte, no diseño. Con lista blanca la redacción del estado deja de
importar: lo único que desbloquea es la aprobación explícita del dueño.

## Pasos

1. Resuelve `isolation` para el repo del plan (`devflow.config.yml` → `repos[].isolation`, o el
   argumento si vino). Si es `worktree`: `git fetch origin` + `git checkout <rama-base> && git
   pull --ff-only` **antes** de `git worktree add -b <type>/<TASK-ID>-<slug> ../<repo>-<TASK-ID>
   <rama-base>` — saltarse el fetch deja un worktree construido sin una dependencia que ya
   mergeó en origin, y nada falla en voz alta.
2. Corre las fases 0–7 de `workflow/TASK-SESSION.md`, despachando **por el `kind` del repo**:

   | `kind` | Agente | Evidencia que exige su Fase 7 |
   |---|---|---|
   | `backend` | `backend-dev` | consumo real del endpoint/CLI, `.txt` diffeable |
   | `frontend` | `frontend-dev` | captura del navegador real |
   | `mobile` | `mobile-dev` (solo si `agents.mobile_dev.enabled`) | captura de dispositivo + turno en `.locks/` |
   | `infra` · `data` · `other` | `generic-dev` | la salida real de `repos[].verify_surface` |

   **Un `kind` que no está en la tabla no se despacha al más parecido: se pregunta.** Y si el repo
   es `other` con `verify_surface` en `null`, te detienes ahí — ese repo no tiene Fase 7 posible
   hasta que alguien declare qué se ejecuta para comprobar el cambio.
3. Fase 5: invoca `conformance-reviewer` con el diff — nunca con tu razonamiento de esta sesión.
4. Fase 6.5: si `gates.e2e_required`, corre la suite E2E declarada para el repo; si no, reporta
   `Fase 6.5 omitida — no configurada`.
5. Fase 7.5: escribe el recorrido para el dueño en `## Manual smoke — <TASK-ID>` dentro del
   propio plan, e imprímelo en la sesión.
6. **Fase 7.9 — avisa que QA NO corrió.** `/df-build` no ejecuta `/df-qa`: es un comando aparte
   porque quien construye no puede ser quien verifica de forma independiente. Pero en el ritmo del
   `README.md` § 2, **QA va antes del commit** (paso 5, antes del 6). Así que antes de pedir la
   autorización de la Fase 8, **dilo en voz alta**: *"`/df-qa <TASK-ID>` no se ha corrido"*. Que el
   dueño decida saltárselo es legítimo; que no se entere de que faltaba, no.
7. **Fase 8 — se detiene y pregunta**, siempre, antes de `git commit`/`push`/`gh pr create` —
   `gates.owner_approval_for_push` no se salta aunque todo haya salido verde. Son **dos PRs**: el
   del código contra la rama de despliegue de su repo (ojo: la de `repos[].git`, si esa entrada
   trae la suya, no la global), y **uno solo** del repo de workflow con todo el papeleo que la
   tarea fue acumulando en su rama (plan, aprobación, evidencia, deuda técnica, decisiones). **Los
   dos se abren el mismo día** — ver `workflow/GIT-CONVENTIONS.md` § El papeleo de una tarea se
   acumula.

   **Se protege el merge, no el open.** El del workflow se abre junto con los de producto porque es
   lo que le pone el plan, el QA y la evidencia enfrente a quien revisa el código; sin eso,
   `pr-reviewer` no puede cumplir el contexto obligatorio que su propio prompt le exige. Pero **no
   se mergea** mientras la revisión todavía pueda cambiarlo: un PR abierto sigue recibiendo
   commits, así que la corrección que salga de ahí viaja dentro del mismo PR en vez de necesitar
   uno nuevo de un archivo. Lo que sigue prohibido es abrirlo a mitad de la tarea, conforme salen
   las ediciones.

## Lo que NO hace

- No hace commit/push/PR sin que el dueño lo autorice explícitamente en esta corrida — una
  aprobación anterior no cuenta para esta.
- **No corre `/df-qa` ni `/df-review`** — son comandos aparte, a propósito. Pero **sí avisa que
  faltan** antes de la Fase 8. Callarlo deja al dueño autorizando un push creyendo que se verificó
  todo lo que el proceso pide.
- No continúa si una fase-compuerta (3, 6, 7, 8) falla — reporta y se detiene en el punto exacto.
