# Git Conventions

## La cadena de ramas

```
<type>/<TASK-ID>-<slug>  →  [rama personal, si git.personal_branches]  →
  [rama de integración, si git.integration_branch]  →  git.main_branch
```

Los dos tramos intermedios se apagan en `devflow.config.yml` para un flujo de un solo dev y una
sola rama: la tarea va directo de `<type>/<TASK-ID>-<slug>` a `main_branch`.

**`main_branch` es por repo, no solo global.** El bloque `git:` de la raíz de
`devflow.config.yml` es el default del workspace. Un repo de producto en `repos[]` puede traer su
propio bloque `git:` (típicamente `main_branch`/`pr_target`) cuando la rama que dispara su
despliegue no es la global — es muy común que un repo despliegue desde `develop` y tenga `main`
como rama de release. **Antes de crear una rama o abrir un PR para una tarea, revisa si ese repo
trae su propio `git:` en `repos[]`;** si no trae nada, aplica el default global. Equivocarse aquí
manda el PR a la rama que no despliega, y eso no falla en voz alta: simplemente el cambio nunca
llega a donde alguien lo vea.

## El repo de workflow va por PR

**Las ramas protegidas de este repo no aceptan un commit directo. De nadie — ni del dueño, ni de
quien se sume después, ni del agente.** El único camino es mergear un pull request. La regla vive
en `devflow.config.yml` → `workspace_repo.git`:

```yaml
protected_branches: [main]
allow_direct_commits: false
```

Esto no cambia la cadena de ramas: sigue siendo `<type>/<TASK-ID>-<slug>` → `main`, sin tramos
intermedios. Lo que cambia es que ese salto **se da con un PR**, no con un push sobre `main`.
"Directo", en este repo, siempre quiso decir *sin ramas intermedias* — nunca *sin PR*.

El flujo completo, tal cual:

```bash
git checkout main && git pull --ff-only
git checkout -b docs/TASK-01-lo-que-toque      # <type>/<TASK-ID>-<slug>
# ... trabajas y comiteas ahí ...
git push -u origin docs/TASK-01-lo-que-toque
gh pr create --base main --fill
gh pr merge <n> --squash --delete-branch       # con una sola persona en team[], mergea el autor
git checkout main && git pull --ff-only
```

### Las tres capas que lo sostienen

| Capa | Dónde vive | A quién frena | Se puede saltar |
|---|---|---|---|
| Hooks de git | `.githooks/pre-commit`, `.githooks/pre-push` | A cualquier persona, en su máquina | Sí — con `--no-verify`, o si nunca corrió el instalador |
| Compuerta del agente | `.claude/hooks/guard-main.sh`, declarada en `.claude/settings.json` | A Claude, en cualquier comando sobre esta carpeta | No desde la sesión; también niega el `--no-verify` |
| Ruleset de GitHub | En el servidor, no en el repo | A todos, incluido quien empuje a mano | **No** — es la única infranqueable |

Las tres dicen lo mismo a propósito. Las dos locales avisan temprano, en la máquina de quien
comitea; la de GitHub es la que de verdad cierra la puerta, porque no depende de que nadie haya
instalado nada.

**Ninguna de las tres trae el nombre del proyecto ni la rama escritos adentro.** Los hooks leen
`protected_branches` y `allow_direct_commits` de `devflow.config.yml` a través de
`scripts/df-config.sh`. Eso importa en un workspace que nace de una plantilla: un hook que dijera
`main` a mano dejaría de proteger el día que un proyecto trabaje sobre `develop`, y un hook que
dijera el nombre viejo dejaría de tener sentido en cuanto alguien renombra la carpeta.

La compuerta del agente mira **comandos, no texto**. Recorta el cuerpo de los heredocs, se queda
solo con los segmentos que ejecutan `git`, y de cada uno lee el **subcomando** — el primer token
después de `git` que no es una bandera global. Sigue **la rama y la carpeta** a lo largo del
comando: un `checkout` o un `cd` previo cambian contra qué rama y qué repo se juzga lo que viene
después. Un push se juzga **por su destino**, no por la rama donde estés parado: borrar una rama ya
mergeada (`git push origin --delete <rama>`) es parte del cierre normal y pasa; lo que se niega es
lo que apunte a una rama protegida, incluido `--all` y `--mirror`, que se la llevan sin nombrarla.
Y reconoce el repo por su **`.git` de verdad, no por el nombre de la carpeta**: una copia de
trabajo (`git worktree`) puede llamarse `<workspace>-cualquier-cosa` y queda cubierta igual.

Esa precisión no es cosmética; se pagó aprendiéndola el mismo día que nació la regla. Una versión
que buscaba las palabras en todo el texto negaba `git checkout -b chore/algo-commit` (por el
nombre de la rama), un `git commit -m "arregla el push a main"` (por el mensaje), y
`git checkout <rama> && git commit` viniendo de `main` — que es justo la forma que esta misma
página sugiere. **Una regla que estorba en lo cotidiano se acaba apagando, y una apagada no
protege nada.**

### El papeleo de una tarea se acumula: un solo PR, en la Fase 8

Una tarea toca el repo de workflow varias veces y en momentos distintos: nace el plan, el dueño
escribe la línea de aprobación, sale una decisión a media tarea, se corrige una historia del
backlog, se enlaza la evidencia, se anota deuda técnica, se ajusta un `test_command` que resultó
estar mal. Con `main` cerrado, cada una de esas ediciones **podría** ser su propio PR de una
línea. No lo es.

**Todas se acumulan en una sola rama por tarea** — `docs/<TASK-ID>-<slug>`, el mismo
`git.branch_pattern` — y entran a `main` en **un solo PR, en la Fase 8**, con la autorización
explícita del dueño. Antes de eso el PR no se abre.

| Momento de la tarea | Dónde queda |
|---|---|
| `/df-plan` escribe el plan | Rama de la tarea, creada desde `main` actualizado. Primer commit |
| El dueño aprueba | La línea `Estado del plan: **aprobado** <fecha> por <nombre>`, en esa misma rama |
| `/df-build` y `/df-qa` corren | **Parados en esa rama** — de ahí leen el plan y su estado |
| Decisiones, evidencia, deuda técnica, correcciones al backlog o a la config | Esa misma rama, conforme salen |
| **Una decisión, una duda o una corrección sale antes de que la tarea tenga plan** | La rama de la tarea **se crea en ese momento**, desde `main` actualizado, y eso es su primer commit. El plan entra después, en la misma rama. **Nunca suelto a `main`** |
| **Se abren los PRs de producto** | Se abre **también el del workflow**, el mismo día, con el papeleo que la tarea lleva hasta ahí. Los dos juntos — es lo que le pone el plan, el reporte de QA y la evidencia enfrente a quien revisa el código |
| **Fase 8**, con autorización | **Se mergea** el del workflow, y es el cierre. Sigue siendo **un** PR de papeleo por tarea: lo que se adelanta es abrirlo, nunca mergearlo |

Son **dos PRs por tarea en dos repos distintos** — uno de código, uno de papeleo — nunca dos PRs
del workflow para la misma tarea, ni uno por edición.

### El PR del papeleo se abre con los de producto, y se mergea al final

**Lo que se protege es el merge, no el open.** El PR del repo de workflow **se mergea** cuando la
tarea terminó, con todo lo que escribió adentro; **se abre** el mismo día que los de producto, y
desde ahí sigue recibiendo commits. Un PR abierto no está congelado: la corrección que salga de la
revisión entra como un commit más, que es exactamente lo que esta regla siempre quiso.

«Terminó la tarea» quiere decir que ya no va a entrar nada más al papeleo. Si una ronda de revisión
sobre el PR de producto todavía puede corregir el plan o sumar evidencia —que es lo normal, no la
excepción—, la tarea no terminó: el papeleo **no se mergea** todavía, y esa corrección viaja en el
mismo PR en vez de necesitar uno nuevo de un archivo.

**Lo que sigue prohibido es abrirlo a mitad de la tarea**, conforme salen las ediciones: porque
salió una decisión, o se corrigió una historia del backlog, cuando todavía faltan el build y el QA.
Para cuando existen los PRs de producto eso ya pasó, y lo único que falta por entrar al papeleo es
justo lo que traiga la revisión.

> **Por qué se abre temprano, y no al final.** La versión anterior de esta regla decía que el PR
> del workflow se abría **al final**, y eso chocaba de frente con otra regla del mismo workflow:
> `.claude/agents/pr-reviewer.md` exige leer `docs/tasks/<TASK-ID>/plan.md` —criterios de
> aceptación y causa raíz— como contexto **obligatorio**, y ese archivo no existía en `origin`
> hasta después de la revisión. Las dos no se podían cumplir a la vez. Quien revisaba el código lo
> hacía sin el plan, sin el reporte de QA y sin la evidencia enfrente, que es justo el material que
> vuelve útil una revisión.

**La excepción:** un cambio de workflow que **no pertenece a ninguna tarea** (afinar una regla,
arreglar una compuerta, dar de alta a alguien en el equipo) va en su propio `chore/` con su propio
PR. No se cuela en la rama de una tarea: mezclarlos vuelve ilegible el PR de la tarea, y el
revisor pierde justo lo que vino a ver.

**Por qué así, y no un PR por edición:** el diff de la tarea se lee de una vez y en orden, con el
plan, la evidencia y las decisiones juntos — que es exactamente el material que `pr-reviewer` pide
como contexto obligatorio. Y `main` no se llena de commits de una línea que por separado no dicen
nada.

**El costo, dicho de frente:** mientras la rama viva, `main` no tiene el plan de esa tarea. Si otra
persona necesita leerlo, lo lee en el PR o en la rama en GitHub — no se pierde, pero no está en
`main`. Es el precio de no fragmentar el historial, y con más de una persona conviene abrir el PR
temprano en modo borrador para que sea visible.

### Un clon nuevo: un solo paso

`core.hooksPath` es configuración local de cada clon — git **no** la trae dentro del repo. Quien
clone este workspace corre esto una vez y ya:

```bash
bash scripts/install-hooks.sh          # Windows: pwsh -File scripts/install-hooks.ps1
```

Sin ese paso los hooks están en el repo pero apagados, y ese clon puede comitear en `main` hasta
que el ruleset de GitHub le rebote el push.

### Si te agarra parado en main con cambios sin comitear

No se pierde nada: lo que está sin comitear viaja solo al cambiar de rama.

```bash
git checkout -b <type>/<TASK-ID>-<slug>   # se lleva lo que tenías en el área de trabajo
git commit -m "..."
```

Y si `main` ya tiene commits locales sin subir, se marcan en una rama y `main` vuelve a donde
está el remoto:

```bash
git branch <type>/<TASK-ID>-<slug>        # los commits quedan a salvo en una rama nueva
git reset --hard origin/main              # main vuelve a lo que hay en GitHub
git checkout <type>/<TASK-ID>-<slug>      # sigues ahí, y de ahí sale el PR
```

### La capa de GitHub: cómo se aplica, y quién puede

Un *ruleset* es la regla que GitHub aplica en su propio servidor: mientras exista, rechaza el push
antes de escribir nada, sin importar qué tenga configurado la máquina de quien empuja. **Es la
única capa que no se salta**, y por eso vale la pena aplicarla el primer día del proyecto.

La aplica **la cuenta dueña del repo** (o alguien con `admin`), con `gh auth login` desde esa
cuenta, o desde la web en *Settings → Rules → Rulesets → New branch ruleset*.

```bash
gh api -X POST repos/<owner>/<repo>/rulesets --input - <<'JSON'
{
  "name": "main solo por PR",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false
      } },
    { "type": "deletion" },
    { "type": "non_fast_forward" }
  ]
}
JSON
```

Qué hace cada pieza:

- `bypass_actors: []` — **nadie** se salta la regla, ni el dueño del repo. Es lo que hace que "de
  nadie" sea literal.
- `pull_request` con `required_approving_review_count: 0` — obliga a que el cambio entre por un
  PR, sin exigir la aprobación de otra persona. Es lo que corresponde mientras `team` tenga una
  sola fila (`require_second_reviewer: false`). Cuando se sume alguien, sube a `1` aquí **y**
  cambia esa bandera en `devflow.config.yml` — los dos lugares, o quedan diciendo cosas distintas
  y manda GitHub.
- `deletion` y `non_fast_forward` — nadie borra `main` ni la reescribe con un push forzado.

Para comprobar que quedó, y con qué reglas:

```bash
gh api repos/<owner>/<repo>/rulesets
gh api repos/<owner>/<repo>/rules/branches/main     # las reglas que aplican a main hoy
```

**Si `gh api` responde 404 sobre un repo que sabes que existe, no es que no exista: es que la
cuenta autenticada no alcanza.** GitHub oculta la existencia en vez de decir "no puedes".
Compruébalo con `gh api repos/<owner>/<repo> --jq '.permissions'`.

Cuando esté aplicado, `workspace_repo.enforcement.github_ruleset` en `devflow.config.yml` pasa de
`pendiente` a `activo` — el mismo día, no "luego". Un archivo que dice `pendiente` sobre algo ya
hecho es peor que uno que no dice nada.

## Tipos de rama y su base

| Tipo | Desde | Cuándo |
|---|---|---|
| `feat/` | `main_branch` | Funcionalidad nueva |
| `fix/` | `main_branch` | Corrección de bug, sin urgencia de producción |
| `refactor/` | `main_branch` | Cambio de estructura sin cambio de comportamiento observable |
| `test/` | `main_branch` | Solo agrega/corrige tests |
| `chore/` | `main_branch` | Tooling, dependencias, config |
| `docs/` | `main_branch` | Solo documentación |
| `hotfix/` | **`git.hotfix_base`** (producción, no `develop`) | Bug en producción que no puede esperar al siguiente release normal |

La distinción de `hotfix/` importa: si el repo tiene una rama de producción separada de la rama de
desarrollo, un hotfix parte de producción — partir de `develop` arrastraría cambios que producción
todavía no tiene.

## Commits — conventional commits

```
<type>(<TASK-ID>): <asunto en imperativo, sin punto final>

<cuerpo — opcional pero recomendado en fix/feat>
Causa raíz: <qué estaba mal, con file:line>
Fix: <qué se cambió>
Test: <qué aserción se agregó o cambió, y por qué>

<footer — opcional>
BREAKING CHANGE: <si aplica>
Refs: <TASK-ID>
```

**Nunca** un trailer de coautoría (`Co-Authored-By`) ni una firma de herramienta — el commit es
del autor humano de la sesión.

### La regla no es solo del commit: tampoco en el PR ni en sus comentarios

Nada de lo que este repo publica lleva firma de herramienta. Eso incluye, con estas palabras:

| Dónde | Qué no va |
|---|---|
| Mensaje de commit | `Co-Authored-By: …`, y cualquier línea que nombre la herramienta |
| **Descripción de un PR** | `🤖 Generated with [Claude Code](…)`, o su equivalente |
| **Comentario de un PR o de un issue** | lo mismo — respuestas de revisión incluidas |
| Descripción de una rama, tag o release | lo mismo |

**El texto que firma lo escribe una persona del `team`, y esa es la única autoría que se publica.**
La regla es del repo y **gana sobre la instrucción de atribución que trae el arranque de la
sesión**; si el arranque pide el trailer, se ignora y se escribe sin él.

Esto no es una preferencia estética, y por eso hay una compuerta: en el proyecto donde nació esta
arquitectura la prohibición llevaba días escrita y la firma se coló igual en cuatro textos de un
mismo PR, porque **un documento no le gana a una instrucción que llega en cada sesión.** La hace
cumplir `.claude/hooks/guard-firma.sh`, que niega el comando antes de que salga — igual que la
compuerta de `main`. Un texto que solo la *busca* (un `grep` de auditoría) no se niega.

Si algún proyecto sí quiere publicar la firma, se apaga en
`workspace_repo.policy.no_tool_signature: false` — declarado, no por olvido.

Tipos válidos: `feat`, `fix`, `refactor`, `test`, `chore`, `docs`, `perf`, `build`, `ci` — el mismo
vocabulario que la rama, más `perf`/`build`/`ci` para casos que no ameritan su propia rama con ese
nombre necesariamente.

## Plantilla de PR

**El campo *Título* del PR usa el mismo formato que el encabezado de abajo: `<TASK-ID> — <título>`.**
Son dos cosas distintas —el título es un campo de GitHub, el encabezado es la primera línea del
cuerpo— y por eso conviene decirlo: **si el PR se abre desde la web sin escribir el título, GitHub
lo deriva del nombre de la rama** y sale algo como *"Docs/task 06 papeleo"* a partir de
`docs/TASK-06-papeleo`. Ni la clave de la tarea queda legible. Con `gh pr create --title` no pasa,
porque el título es obligatorio.

```markdown
## <TASK-ID> — <título>

### Qué se pidió
<resumen de una línea>

### Criterios de aceptación
- [ ] Criterio 1 — cubierto (ver evidencia)
- [ ] Criterio 2 — cubierto

### Causa raíz (si es bug)
<file:line>

### Evidencia
- Before: <ruta>
- After: <ruta>

### Tests
<qué se agregó/cambió y por qué esa aserción estaba mal antes>

### Superficies tocadas
<confirmación de que ninguna es de otro dueño según `surfaces`/`schema_owners`>

### Qué no se pudo verificar, y por qué
<honesto — no se rellena con "todo verificado" si no es cierto>
```

## Versionado semántico (semver) — opcional, por repo

Solo aplica a repos con `versioning.enabled: true` en `devflow.config.yml`, y solo se ejecuta con
`/df-version` — nunca dentro de `/df-build`. El bump se deriva de **todos los commits acumulados
desde el último tag**, con el tipo más alto ganando:

| Se encontró desde el último tag… | Bump |
|---|---|
| Algún commit con footer `BREAKING CHANGE:`, o `type!:` en el encabezado (ej. `feat!:`) | **major** |
| Si no hay major: algún `feat` | **minor** |
| Si no hay major ni minor: algún `fix` o `perf` | **patch** |
| Solo `chore`/`docs`/`test`/`refactor` (sin cambio de comportamiento observable) | **ninguno** — no se versiona por rutina |

Esta tabla es la **fuente canónica** del mapeo — `/df-version` la sigue, no la re-deriva con su
propio criterio; si en algún momento el mapeo cambia, cambia aquí y solo aquí.

### Cuándo se corre: **el bump viaja dentro del PR de la tarea**

`/df-version` se corre **en la misma rama de la tarea**, dentro de su worktree, y su commit
`chore(release): X.Y.Z` con su tag entra al PR de la tarea. **No hay un PR aparte solo para el
bump, y no se espera al merge.**

El motivo es el que hace la diferencia entre una regla que se cumple y una que no: si el bump
espera a que el PR esté aprobado y mergeado, depende de que alguien se acuerde de correrlo después.
Eso se olvida. Dentro de la rama, el número viaja con el cambio que lo justifica.

- **Se corre al abrir el PR**, no al final — así no queda como último pendiente.
- **Si una ronda de comentarios agrega commits, se vuelve a derivar antes del merge.** La tabla de
  arriba ya resuelve el caso: una ronda de puro `docs`/`chore`/`test`/`refactor` **no mueve la
  versión**; una con `fix`/`perf` la mueve a patch. Una tarea puede consumir más de un número, y la
  versión publicada es la del último tag.
- **El PR se mergea con merge commit, nunca con squash ni rebase.** Con el bump dentro de la rama,
  un squash deja el tag apuntando a un commit que nunca entra a la rama de release: un tag fuera de
  la historia. Conviene **apagar `Allow squash merging`** en los ajustes del repo (GitHub →
  Settings → General → Pull Requests) para que la regla no dependa de acordarse al mergear; hasta
  entonces, el merge de un PR con bump se hace a mano con **Create a merge commit**.
- **Con dos PRs abiertos a la vez, los dos derivan desde el mismo último tag y los dos reclaman el
  mismo número.** El que mergea segundo trae la rama de release y **vuelve a derivar** antes de
  mergear — su bump y su tag quedaron viejos.

Mecánica, cuando `versioning.strategy: npm`:
```bash
npm --prefix <repo> version <patch|minor|major> -m "chore(release): %s"   # crea commit + tag
git -C <repo> push && git -C <repo> push --tags
```
El tag es parte del contrato — nunca se corre con `--no-git-tag-version`. Si `strategy: manual` (o
el stack no tiene un equivalente automatizado), `/df-version` reporta el bump derivado y el número
de versión siguiente, y el dueño lo aplica con la herramienta de su stack (ej. `dotnet` no tiene un
comando de bump estándar; Go usa el tag de git directamente sin tocar ningún archivo).

Si `versioning.github_release: true`, el release de GitHub se genera con
`gh release create <tag> --generate-notes` — las notas salen de los commits, nunca se escriben a
mano, para no crear una segunda fuente de verdad del historial.

## Reglas de merge que evitan el bloqueo mutuo

- Un PR **sin** segundo revisor requerido (`require_second_reviewer: false`, o un solo dev en
  `team`) se mergea uno mismo, el mismo minuto — dejarlo `Open` esperando una aprobación que nadie
  debe es el error, no la prudencia.
- El único hop con revisor obligatorio es el que la config declare
  (`git.require_second_reviewer: true` con más de una persona en `team`) — normalmente la entrada
  a `main_branch` o a `integration_branch`.
- Nadie mergea su propio PR en el hop que sí requiere revisor.

## Limpieza después del merge — la contraparte obligatoria

**Esto se ejecuta en la Fase 11** (`workflow/TASK-SESSION.md`), disparada por el mismo merge que
cierra la fila de velocity. Lo de aquí abajo es el procedimiento y el porqué; la fase es quien lo
corre. Que exista una fase y no solo esta página es deliberado: escrito aquí solo, era prosa de
consulta que dependía de que alguien se acordara — y no se ejecutaba.

`devflow.config.yml` → `git.delete_branch_on_merge: true`. **Una rama de tarea no sobrevive a su
propio merge**, ni en `origin` ni en local. No se pierde nada: los commits ya viven en la rama base
y GitHub conserva la ref del PR, así que un PR mergeado se sigue abriendo y diffeando aunque su
rama ya no exista.

El motivo no es estética. `/df-status` lee ramas y worktrees vivos para reportar trabajo en curso y
calcular cuánto paralelismo queda contra `limits`. Una rama mergeada que sigue viva se cuenta como
trabajo abierto que no existe, y el reporte miente.

**Del lado de GitHub hay dos caminos, y el automático depende de un permiso que quizá no tienes.**

*Automático, una sola vez por repo* — es el bueno, porque deja de depender de que alguien se
acuerde:

```bash
gh repo edit <owner>/<repo> --delete-branch-on-merge
```

⚠️ **Exige permiso `admin` sobre el repo.** Con solo `push` la API responde **404**, no 403 —
GitHub oculta la existencia en vez de decir "no puedes". Si ves ese 404, no es que el repo no
exista: es que no eres admin. Compruébalo con:

```bash
gh api repos/<owner>/<repo> --jq '.permissions'
```

Y ojo con lo que reporta: `deleteBranchOnMerge: null` **no quiere decir "apagado"** — quiere decir
que sin admin la API ni siquiera lo reporta. No confundas ese `null` con un `false`.

El ajuste lo aplica una persona con admin desde el navegador: *Settings → General → Automatically
delete head branches*. Hasta entonces, manda el camino de abajo.

*Por PR, sin necesitar admin* — con permiso de `push` basta:

```bash
gh pr merge <n> --delete-branch          # mergea y borra la rama en origin, en un paso
gh api -X DELETE repos/<owner>/<repo>/git/refs/heads/<rama>   # si el PR ya se mergeó sin borrarla
```

**Del lado local, después de mergear:**

```bash
git checkout <rama-base> && git pull --ff-only
git fetch --prune                 # borra las refs origin/* de ramas que ya no existen
git branch -d <type>/<TASK-ID>-<slug>   # -d, NUNCA -D: si no está mergeada, -d se niega
```

Usa siempre **`-d` minúscula**. Es la red de seguridad: si la rama tiene algo sin mergear, `-d`
falla y te obliga a mirar. `-D` borra sin preguntar y ahí sí se pierde trabajo.

`git fetch --prune` sustituye a `git remote prune origin` — hace lo mismo y de paso trae lo nuevo.
Ninguno de los dos toca ramas locales: solo limpia las refs `origin/*` que quedaron colgando.

**Auditar lo que quedó vivo de antes:**

```bash
git branch -r --merged origin/<rama-base>     # mergeadas y todavía en origin → sobran
git branch -r --no-merged origin/<rama-base>  # sin mergear → NO se tocan
```

**Y el worktree, si la tarea usó `isolation: worktree`:** borrarlo es parte del mismo cierre, no un
paso aparte — ver `workflow/TASK-SESSION.md` § Fase 11, que trae el `git worktree remove` y qué
hacer cuando falla por artefactos de build sin comitear.

**Lo que NUNCA se borra:** `main_branch`, `hotfix_base`, la rama de integración si existe, y
cualquier rama de larga vida del repo (`main`, `release`, `develop`). La regla aplica solo a ramas
de tarea — las que nacen del patrón `git.branch_pattern`.
