---
name: df-review
description: >-
  Lado revisor de un PR — la descripción de la tarea y los criterios de aceptación como contexto
  obligatorio, commit por commit, merge solo con autorización. Úsalo cuando pidan revisar, aprobar
  o mergear un PR («revisa este PR», «checa el PR 12», «¿se puede mergear?»).
argument-hint: "[<repo>] <número de PR> [qué mirar en particular]"
allowed-tools: Read, Grep, Bash(git *), Bash(gh pr *), AskUserQuestion
---

## A qué repo apunta

Un workspace tiene varios repos con PRs — los de `repos[]` y el de workflow — y **cada uno numera
desde 1**. Un `<n>` a secas no identifica nada: el #11 puede existir en todos y ser un PR distinto
en cada uno. `gh` sin `--repo` resuelve por el directorio donde está parada la sesión; eso no es
decidir, es heredar un accidente, y es justo lo que este comando no hace.

El repo se resuelve **antes que cualquier otra cosa**, en este orden:

| | Cómo |
|---|---|
| **1. Lo pasas tú** | `/df-review <repo> <n>`. `<repo>` es un `name` de `devflow.config.yml` — `repos[].name` o `workspace_repo.name`. Gana siempre: no se discute ni se "corrige" contra el plan. Pero **sí pasa por la compuerta de abajo**, porque el que puede estar equivocado es el número |
| **2. Se infiere de la tarea** | Sin `<repo>`: le preguntas ese `<n>` a todos los remotos del workspace, sacas el `<TASK-ID>` del título o la rama de los que existan, y la línea `Repo(s):` del `plan.md` de esa tarea desempata |
| **3. Se pregunta** | Si quedan dos candidatos o más, si no queda ninguno, o si la tarea no tiene plan: `AskUserQuestion`, con el título de cada PR a la vista para que se elija viendo, no adivinando |

**Nunca se cae de vuelta al repo de workflow por ser el directorio de la sesión** — ni como último
recurso, ni "porque es lo más probable". Si el paso 2 no deja exactamente un candidato, se
pregunta: revisar el PR equivocado es peor que una pregunta de más, y sale barato equivocarse
callado porque el número casi siempre existe en algún lado.

**El plan solo desempata si los candidatos son de la misma tarea.** El caso que rompe la
inferencia se ve así:

```
<workflow>  #11   docs/TASK-01-evidencia-post-revision   → TASK-01
<repo-api>  #11   feat/TASK-06-gestion-de-usuarios       → TASK-06
<repo-web>  #11   no existe
```

Ahí no hay "el plan de la tarea" que consultar — son dos tareas distintas. Se pregunta, con las
dos líneas a la vista. El paso 2 cierra solo cuando los candidatos comparten `<TASK-ID>` y la
línea `Repo(s):` nombra a uno de ellos y no al otro.

El remoto sale del clon, no de una cadena copiada en la config — `git -C <path> remote get-url
origin`, con el `path` de esa entrada. Así no hay dos lugares que puedan discrepar.

**El papeleo es la trampa del paso 2:** toda tarea de producto tiene *además* un PR en el repo de
workflow, aunque su línea `Repo(s):` solo nombre repos de producto. Por eso el desempate mira el
PR que de verdad existe con ese número y no solo lo que dice el plan — un `<n>` cuya rama es
`docs/TASK-06-papeleo` es del workflow aunque el plan diga otra cosa.

El `plan.md` se lee **parado en la rama de la tarea**, no en la rama protegida: ahí es donde el
papeleo se acumula hasta la Fase 8, así que en `main` puede no existir todavía.

### La compuerta: se confirma el PR antes de tocarlo, siempre

Resolver no es acertar. Los tres caminos de arriba terminan en **una sola compuerta**, y es
`AskUserQuestion` — **no una línea impresa**. Anunciar "voy por el #11 del backend" y seguir de
largo no es una compuerta: esa línea se la lleva el scroll mientras el dueño lee otra cosa, y para
cuando levanta la vista ya hay medio reporte escrito sobre el PR equivocado.

Se para **antes de leer el diff, antes de invocar `pr-reviewer`, antes de cualquier `gh` que no
sea el de identificar el PR.** Lo que se pone enfrente es la credencial completa, no el número:

```
Repo    <repo-api>  ·  <owner>/<repo-api>
PR      #11 — TASK-06 — Gestión de usuarios y roles
Rama    feat/TASK-06-gestion-de-usuarios → develop
Autor   <usuario>  ·  Estado: OPEN  ·  3 commits
Cómo    inferido: Repo(s) del plan de TASK-06 lo nombra; el #11 del workflow es de TASK-01
```

**El título y el autor son lo que de verdad ataja el error**, más que el nombre del repo: quien
pidió "el 11" tenía una tarea en la cabeza, y lee «TASK-06 — Gestión de usuarios» donde esperaba
«TASK-01 — Evidencia regenerada». El renglón `Cómo` dice de dónde salió la elección, para que una
inferencia no se lea igual que una instrucción.

Y la compuerta **ofrece los candidatos, no un sí/no**, cuando hubo más de uno: cada PR vivo con
ese número es una opción con su título. Un "no" nunca vuelve a adivinar — pide el repo.

Confirmado el PR, **esa identidad manda hasta el final de la sesión**: si algo más adelante —la
publicación del comentario, el merge, el cierre de la fila de velocity— apunta a otro remoto o a
otro número, te detienes y lo dices. Una revisión no cambia de PR a media corrida.

Resuelto y confirmado el repo: **todas** las llamadas a `gh` llevan `--repo`, y la primera línea
del reporte dice a qué repo apuntó, junto al rótulo de revisor.

## Quién corre esta sesión

Identidad por `git config user.name`, resuelta contra `devflow.config.yml` → `team`.

**El bloqueo de autorevisión depende del tamaño del equipo**, no es absoluto:

| `team` | Si eres el autor del PR |
|---|---|
| **Dos o más personas** | **Te detienes.** Nadie revisa su propio PR cuando hay quien lo haga. Dices quién sí puede |
| **Una sola persona** | **Corres igual**, y rotulas el reporte como **AUTOREVISIÓN** |

La regla existe para que nadie se apruebe solo **cuando hay alternativa**. Sin alternativa,
negarse no produce una revisión mejor: produce **ninguna**. Las cinco preguntas de `pr-reviewer`
son una lista de verificación, no un juicio de confianza — encuentran cosas aunque las corra quien
escribió el código.

**Lo que la autorevisión NO es:** un segundo par de ojos. El reporte tiene que decirlo en su
primera línea, para que nadie lea el veredicto como si lo hubiera dado otra persona.

## Pasos

1. **Resuelve a qué repo apunta el `<n>`** y **detente en la compuerta** — `AskUserQuestion` con
   la credencial del PR (repo, número, título, rama, autor, y cómo se resolvió), antes de leer el
   diff y antes de invocar a nadie. Ver § A qué repo apunta. Sin un sí explícito no sigues, y esto
   vale también cuando el repo te lo pasaron en el argumento.
2. `gh pr view <n> --repo <remoto>` + `gh pr diff <n> --repo <remoto>` + lee
   `docs/tasks/<TASK-ID>/plan.md` parado en la rama de la tarea (el `<TASK-ID>` sale de la rama o
   del título del PR).
3. Invoca `pr-reviewer` con ese contexto — el repo resuelto entre los datos que le pasas, no algo
   que él vuelva a adivinar — y las cinco preguntas de su prompt.
4. Publica el resultado como comentario de PR: sin saludo, sin cierre, veredicto por pregunta.
5. Si algo falla, dice **qué archivo y qué se esperaba** — nunca lo arregla.
6. **Bifurca según el veredicto** (§ El camino verde): con algo que cambiar, termina ahí y no
   menciona el merge. Verde de las cinco, una sola `AskUserQuestion` que aprueba y mergea.
7. **Con el merge confirmado, cierra la fila de velocity de esa tarea antes de terminar** — `End`,
   `Hours` y `Status` (ver `workflow/TASK-SESSION.md` § Fase 10). Aplica igual si el PR **ya
   estaba mergeado** al llegar aquí, o si lo mergeó otra persona: el `End` sale del sello del
   commit de merge y la nota dice de dónde salió. Dejar la fila abierta con el PR mergeado no es
   un pendiente menor — es lo que hace que `/df-report` compare mal las horas.
8. **Y la limpieza, seguida** — `workflow/TASK-SESSION.md` § Fase 11: borrar la rama en `origin` y
   en local, y el worktree si lo hubo. Mismo disparador que la fila de velocity, misma sesión.

## El camino verde: aprobar y mergear en la misma respuesta

**Solo cuando no hay nada que cambiar.** Las cinco preguntas verdes, cero hallazgos, cero
"esto se podría mejorar". Entonces el comentario del PR se publica y **acto seguido** sale una
`AskUserQuestion` al revisor:

> Las cinco preguntas salieron verdes y no hay nada que corregir.
> ¿Apruebo y cierro? Detrás de este sí van **cinco cosas**: aprobar, mergear, borrar la rama en
> `origin` y en local, borrar el worktree si lo hubo, y cerrar la fila de velocity.
> — `Sí, aprobar y cerrar` / `No, lo dejo abierto`

Con un sí: `gh pr review <n> --repo <remoto> --approve`, después
`gh pr merge <n> --repo <remoto> --merge --delete-branch`, y sigues a los pasos 7 y 8 sin volver a
preguntar. Es **una** decisión, no tres — que es justo lo que evita el PR verde que se queda
abierto tres días esperando a que alguien "le dé el último clic".

**La pregunta enumera lo que viene detrás, y no es adorno:** ninguna de las cinco se deshace sin
trabajo, y el worktree es la peor — puede tener algo que quien dice "sí" no sabe que está ahí. Un
sí a "¿lo mergeo?" no es un sí informado a "¿y borro el worktree?". La Fase 11 además obliga a
comprobar que `git status` adentro del worktree esté limpio antes de forzar nada, así que la
enumeración es el aviso y la fase es la red.

**Si hay UNA sola cosa que cambiar, esta pregunta no existe.** Ni "¿mergeo de todos modos?", ni
"¿quieres que lo apruebe igual?", ni dejarla caer al final del comentario. El comentario se
publica con los hallazgos y la sesión **termina ahí**, en manos del autor. Una observación menor
sigue siendo una observación: el umbral es cero, no "nada grave".

Lo que este camino **no** relaja:

- **Sigue siendo una pregunta, nunca un automático.** Verde no es permiso; el sí del revisor es el
  permiso, y se pide cada vez.
- **No convierte una autorevisión en aprobación.** Con dos personas en `team` el comando ya se
  detuvo antes de llegar aquí (§ Quién corre esta sesión). Y si alguna vez corre en autorevisión,
  `--approve` sobre tu propio PR lo rechaza GitHub — no lo forces ni lo escondas: dilo, y pregunta
  solo por el merge, que `require_second_reviewer: false` sí permite.
- **No decide quién puede mergear** — eso sigue siendo de `require_second_reviewer`
  (`workflow/GIT-CONVENTIONS.md`), y es una regla distinta de quién revisa.
- **No elige el modo de merge por costumbre.** Si el PR trae un bump de `/df-version`, va con
  merge commit y nunca con squash: un squash deja el tag apuntando a un commit que no entra a la
  rama de release.

## Lo que NO hace

- **No mergea sin autorización explícita del dueño, cada vez** — ni siquiera en autorevisión, y
  aunque las cinco preguntas salgan verdes. El camino verde acelera la pregunta; no la sustituye.
- **No ofrece mergear un PR que tiene algo que cambiar.** Ni con una observación menor, ni
  "cuando arregles esto". Con hallazgos, el merge no se menciona.
- **No presenta una autorevisión como si fuera una revisión de otra persona.** El rótulo va en la
  primera línea del comentario del PR.
- **No adivina el repo por el directorio donde arrancó la sesión.** Un `<n>` que no resuelve a
  exactamente un candidato se pregunta.
- **No empieza a revisar con el PR solo anunciado.** Anunciar no es confirmar: sin el sí de la
  compuerta no se lee el diff ni se invoca a `pr-reviewer`, aunque la resolución haya quedado
  limpia y con un único candidato.
- **No cambia de PR a media corrida.** La credencial confirmada al inicio es la que vale hasta el
  final; si algo apunta a otro remoto o a otro número, se detiene y lo dice.
- No arregla lo que revisa — lo comenta y regresa al autor.
