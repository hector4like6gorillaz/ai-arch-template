# Task Session — el flujo para una tarea

**Aplica a:** toda tarea que pasa por `/df-plan` → `/df-build`.
**Compañeros:** `devflow.config.yml` (qué está encendido), las skills de standards, y
`reports/velocity/<VELOCITY_FILE>`.

Una sesión trabaja una tarea. Las fases van en orden. **Las fases 3, 6, 7, 7.5, 7.9 y 8 son
compuertas: no se pasan afirmando que están bien** — cada una exige una evidencia concreta y
verificable.

**Ojo con la 7.9:** es la única compuerta que `/df-build` **no ejecuta** —`/df-qa` es un comando
aparte, y esa separación es deliberada—. Pero eso no la vuelve opcional ni la saca del orden: va
**antes** del commit, no después del merge. El `README.md` § 2 es la fuente del ritmo completo, y
`/df-build` por sí solo **no** lo cubre de punta a punta.

## Fase 0 — Sellar y ramificar

`date +"%H:%M"` es la primera acción absoluta, antes de leer nada — investigar la tarea ya son
minutos facturables. Ese sello viaja como `Start` a la fila de velocity.

Resuelve `isolation` para el repo (`branch` o `worktree`, o `auto` decidido por si hay más de una
tarea viva sobre ese repo). Si es `worktree`: **`git fetch origin` y fast-forward la rama base
ANTES de cortar la rama o el worktree** — un worktree cortado de un ref local desactualizado
construye la tarea sin una dependencia que ya mergeó en origin, y **nada falla en voz alta**: el
código simplemente no está y la sesión re-diagnostica un bug que ya se había arreglado.

**Lo que cortas aquí se borra en la Fase 11**, cuando el PR mergea — el worktree y la rama. El
procedimiento vive allá y no aquí, porque esta fase no se vuelve a leer el día del merge.

## Fase 1 — Cargar la tarea (contexto mínimo viable)

El plan (`docs/tasks/<TASK-ID>/plan.md`) es la fuente de verdad — no se re-planea. Abre la fila de
velocity (append-only, no se lee el archivo completo para esto). Mantén una lista de fases como
guardia anti-salto: cada fase completada se marca antes de pasar a la siguiente.

## Fase 2 — Cargar solo lo que hace falta

Lee **solo el § Index** de la skill de standards que aplique — cada fila resume la regla en una
línea, y trae una columna "ábrela cuando…" que decide si abres la sección profunda, con
`offset`+`limit`, no el archivo entero.

## Fase 3 — COMPUERTA: fijar la línea base antes de tocar código

Si es un bug: reprodúcelo. Si es una feature: fija el comportamiento actual de lo que vas a tocar.
En los dos casos, evidencia `before-*` (ver `workflow/EVIDENCE-SPEC.md`) antes de escribir una
sola línea de código de producto. **No se escribe un fix para un defecto que no se ha visto.** Si
no reproduce, la fila cierra `investigation`, no se fuerza un fix a ciegas.

## Fase 4 — Implementar

Las subtareas del plan, en su orden, dentro de su rango de horas. Si el trabajo real excede el
rango, **para en el punto de divergencia** y repórtalo — no sigas adivinando alcance.

## Fase 5 — Revisión de conformidad (subagente independiente)

Pasa el diff del working tree a `conformance-reviewer` — recibe el diff y las standards, nunca el
razonamiento de esta sesión. Esa independencia es todo su valor. Aplica sus PASS/ISSUE; un
desacuerdo se argumenta en el PR, no se descarta aquí.

## Fase 6 — COMPUERTA: tests

Lint y typecheck limpios, suite verde, **y un test que falla sin el fix** — verificado apartando
el fix con `git stash`, corriendo la suite en rojo, y regresándolo. Si se modificó un test
existente, se dice qué aserción cambió y por qué estaba mal (nunca se ajusta un test para que dé
verde sobre el comportamiento roto).

## Fase 6.5 — E2E (CONDICIONAL — solo si `gates.e2e_required`)

Si la config no lo pide, se reporta `Fase 6.5 omitida — no configurada` y se continúa. Si lo pide,
corre la suite E2E declarada para el repo y adjunta su salida como evidencia.

## Fase 7 — COMPUERTA: verificar en la superficie real

No basta con que la suite pase. Backend: consumir el endpoint de verdad y capturar
`after-api-*.txt`. Frontend: navegador real, `after-web-*.png`. Mobile: dispositivo/emulador real,
tomando turno en `.locks/` primero. En todos los casos, **re-verificar que el síntoma original
desapareció** — no solo que "el código nuevo corre".

**Si esta fase levanta Docker (ej. Postgres real para migraciones/seed/endpoints):** al terminar,
tira el stack con `docker compose down -v` (o `docker rm -v`/`docker volume rm` explícito si se
levantó un contenedor suelto sin compose) — el `-v` no es opcional. Sin él, el volumen nombrado
sobrevive al contenedor y queda huérfano; la siguiente corrida de verificación puede arrancar
sobre datos de una corrida anterior en vez de una base limpia, produciendo un falso positivo o un
falso negativo silencioso.

## Fase 7.5 — COMPUERTA: entregarle al dueño cómo comprobarlo

Un recorrido numerado, ejecutable por alguien que no leyó el diff, escrito en el propio plan bajo
`## Manual smoke — <TASK-ID>` e impreso en la sesión. Incluye: cómo se veía el síntoma original,
qué NO se verificó en esta corrida y por qué, qué preguntas quedan abiertas a propósito, y cuál de
los cambios es el más reversible si algo sale mal después.

## Fase 7.9 — COMPUERTA: QA independiente (`/df-qa`)

**No la corre `/df-build`.** Es un comando aparte, a propósito: quien construyó no puede ser quien
verifica de forma independiente. Pero **va aquí**, entre el recorrido para el dueño y el commit —
así lo declara el `README.md` § 2 (paso 5, antes del paso 6).

`qa-tester` verifica contra los **criterios de aceptación del plan**, nunca contra el diff, y está
sesgado a encontrar por qué algo **no** cumple. Es la única pasada que ataca desde fuera: la Fase 5
(conformidad) mira el diff contra las standards, y la Fase 7 comprueba que el síntoma desapareció —
las dos parten de lo que el código dice que hace. QA parte de lo que el cliente pidió.

Produce `docs/tasks/<TASK-ID>/qa-report.md` y un `bug-report-<n>.md` por hallazgo.

**La sesión de `/df-build` se detiene aquí y lo dice en voz alta** antes de pedir autorización para
la Fase 8: *si QA no corrió, el dueño tiene que saberlo antes de autorizar el push*, no después del
merge. Que el dueño decida saltárselo es legítimo; que no se entere de que faltaba, no.

## Fase 8 — COMPUERTA: commit, push, PR

Autorización explícita del dueño **cada vez** — una aprobación anterior no cuenta para esta
corrida. Commit siguiendo `workflow/GIT-CONVENTIONS.md`. Nada que llegue al repo de producto
critica su código existente (eso va a `docs/TECH-DEBT-<dev>.md`, nunca al PR ni a un comentario).

**El papeleo del repo de workflow sale en un solo PR — no en el momento de cada edición.** Todo lo
que la tarea escribió ahí (el plan, la línea de aprobación, decisiones, evidencia, deuda técnica,
correcciones al backlog o a la config) viene acumulándose en la rama de la tarea desde la Fase 0.
**Un** PR con todo eso, abierto el mismo día que los de producto y mergeado aquí, siempre con la
autorización explícita del dueño. Nunca un commit directo sobre la rama protegida, y nunca un PR de
una línea por cada edición — ver `workflow/GIT-CONVENTIONS.md` § El papeleo de una tarea se acumula.

Son dos PRs por tarea, en dos repos: el del código contra la rama de despliegue de su repo, y el
del papeleo contra la rama protegida del repo de workflow.

**El del workflow se abre con los de producto y se mergea al final, completo.** Se abre el mismo
día porque es lo que le da a quien revisa el código el plan, el reporte de QA y la evidencia — sin
eso, `pr-reviewer` no puede cumplir su propio contexto obligatorio. Lo que no da igual es sacar el
papeleo a pedazos conforme salen las ediciones. Y «al final» quiere decir cuando ya no va a entrar
nada más: si la revisión del PR de producto todavía puede corregir el plan o sumar evidencia, la
tarea no terminó y el papeleo **no se mergea** — un PR abierto sigue recibiendo commits, así que esa
corrección viaja dentro del mismo PR en vez de necesitar uno nuevo de un archivo. Ver
`workflow/GIT-CONVENTIONS.md` § El papeleo de una tarea se acumula.

Esta fase **no versiona el repo** — eso es `/df-version` y corre después, sobre la rama de
release, no por tarea individual (ver `workflow/GIT-CONVENTIONS.md` § Versionado semántico).

## Fase 9 — Evidencia final y deuda técnica

Deuda observada fuera del footprint de esta tarea → `docs/TECH-DEBT-<dev>.md`, en el repo de
workflow, nunca en el repo de producto. Enlaza la evidencia final desde donde corresponda
(ticket, issue, o el propio plan).

## Fase 10 — Cerrar o pausar la fila de velocity

`date +"%H:%M"` como `End`, `Hours` a 2 decimales, `Status` del vocabulario cerrado. Una fila por
sesión — nunca se pliega una ventana de trabajo en la fila de otra sesión.

**El merge cierra la fila, en el mismo momento en que se confirma.** No es un paso posterior ni
opcional: si en cualquier fase, comando o conversación se verifica que el PR de una tarea **ya está
mergeado**, se cierra su fila de velocity antes de seguir con otra cosa. Una fila con `Status`
`pr-open` (o cualquier estado en curso) y `End` vacío, cuyo PR ya está mergeado, **es un defecto
del registro**: `/df-report` compara horas contra estimaciones y con esa fila abierta compara mal.

De dónde sale el `End` cuando el merge no se confirma en el momento:

| Situación | `End` |
|---|---|
| Se mergea en esta sesión | `date +"%H:%M"` |
| El PR ya estaba mergeado (otra sesión, u otra persona lo mergeó) | El sello del **commit de merge**, o del `chore(release)` si lo hubo — `git log --format='%ad' --date=format:'%H:%M'` |

En el segundo caso la nota dice **de dónde salió el sello** y qué commit lo respalda, para que la
fila no parezca un dato inventado. Y el mismo merge que cierra esta fila dispara la **Fase 11**:
las dos se hacen seguidas, no una hoy y otra cuando alguien se acuerde. `Hours` sigue siendo
**tiempo trabajado**, nunca el reloj de pared entre `Start` y `End`: si nadie sabe cuánto fue,
**se pregunta**, no se estima en silencio.

## Fase 11 — Limpieza: la rama y el worktree no sobreviven a su merge

**Mismo disparador que la Fase 10 — el merge confirmado — y por eso van juntas, en la misma
sesión.** No es "para después": una rama mergeada que sigue viva es trabajo abierto que no existe,
y `/df-status` lo cuenta contra `limits` para decidir cuánto paralelismo queda. El reporte miente,
y decide mal.

Esta fase existe porque en el proyecto donde nació esta arquitectura el procedimiento ya estaba
escrito en `workflow/GIT-CONVENTIONS.md` § Limpieza después del merge **y aun así no se ejecutaba**:
era prosa de consulta, sin una fase ni un comando que la corriera. Quedaba en que alguien se
acordara — y "alguien" es nadie.

**Local — siempre, y en este orden:**

```bash
git worktree remove <ruta>          # solo si la tarea usó isolation: worktree
git checkout <rama-base> && git pull --ff-only
git fetch --prune                   # limpia las refs origin/* que quedaron colgando
git branch -d <type>/<TASK-ID>-<slug>
```

`-d` minúscula, **nunca `-D`**: si la rama tiene algo sin mergear, `-d` se niega y te obliga a
mirar. Esa negativa es información, no un estorbo.

El `git worktree remove` va **desde el checkout principal** del repo, nunca `rm -rf` a mano
mientras el worktree siga registrado — deja basura en `.git/worktrees/`. Si falla con "Directory
not empty" casi siempre son `node_modules`/`dist`/`coverage` sin comitear: confirma que
`git status` adentro está limpio y, si lo único que sobra son artefactos de build, repite con
`--force`.

**En `origin` — solo mientras el borrado automático siga apagado:**

```bash
gh pr merge <n> --delete-branch                               # si mergeas tú, en un paso
gh api -X DELETE repos/<owner>/<repo>/git/refs/heads/<rama>   # si ya se mergeó sin borrarla
```

Esta mitad **está pensada para desaparecer**. El día que un admin prenda *Automatically delete head
branches* en un repo, deja de correrse ahí: GitHub la borra sola y esto sobra. Mientras el token de
la sesión no sea `admin` en ese repo, no se puede prender desde la terminal y esta mitad sigue
vigente; ver `GIT-CONVENTIONS.md` § Limpieza después del merge.

**Lo que NUNCA se borra:** `main_branch`, `hotfix_base`, la rama de integración si existe, y
cualquier rama que `git branch -r --no-merged origin/<rama-base>` reporte — ésa tiene trabajo que
no está en ningún lado más.

**Auditar lo que quedó vivo de antes**, que es lo que delata si esta fase se saltó alguna vez:

```bash
git branch -r --merged origin/<rama-base>     # mergeadas y todavía en origin → sobran
```

## Referencia rápida

| Fase | Una línea | Compuerta |
|---|---|---|
| 0 | Sellar reloj + fetch/ff-only + rama o worktree | |
| 1 | Cargar el plan, abrir fila de velocity | |
| 2 | Solo el § Index de standards | |
| 3 | Fijar la línea base, evidencia `before-*` | 🚦 |
| 4 | Implementar dentro del rango | |
| 5 | Conformidad por subagente ciego al razonamiento | |
| 6 | Tests + uno que falla sin el fix | 🚦 |
| 6.5 | E2E si `gates.e2e_required` | |
| 7 | Verificar en la superficie real, evidencia `after-*` | 🚦 |
| 7.5 | Recorrido para el dueño + qué no se verificó | 🚦 |
| 7.9 | QA independiente (`/df-qa`) — comando aparte, pero va **antes** del commit | 🚦 |
| 8 | Commit/push/PR con autorización explícita | 🚦 |
| 9 | Evidencia final + deuda técnica | |
| 10 | Cerrar o pausar velocity | |
| 11 | Borrar la rama y el worktree que ya mergearon | |
