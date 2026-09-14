# Arquitectura DevFlow — blueprint ejecutable

> ## 📌 Léeme antes que el resto
>
> **Este documento es el origen, no la última palabra.** Generó la primera instancia de DevFlow, y
> sigue siendo la mejor explicación del *porqué* de cada pieza — por eso se conserva tal cual, sin
> retocarlo.
>
> Pero esa instancia corrió meses sobre un proyecto real y aprendió cosas que aquí no están: dos
> fases más (QA como fase propia, y la limpieza de rama/worktree), las capas que protegen la rama
> principal, los `kind` que no son backend ni frontend, y que las standards son la *forma* y no la
> ley de un lenguaje.
>
> **Si este documento y el template discrepan, manda el template.** La lista completa de
> diferencias, cada una con el caso que la motivó, está en `DELTA-vs-BLUEPRINT.md`.
>
> El § 1.3 (*el prompt de arranque*) ya no hace falta: el template **son** los archivos que ese
> prompt pedía construir. Para instanciarlo se corre `/df-setup`.


> **Qué es este archivo.** No es documentación sobre una arquitectura: es la arquitectura misma,
> en forma de instrucciones que Claude Code ejecuta para construirla. Se abre Claude Code en una
> carpeta vacía, se pega el prompt de arranque (§1.3), y el resultado es un workspace de trabajo
> completo: agentes, comandos, reglas de código, evidencia obligatoria, convención de git y
> reportes locales — listo para que uno o varios devs trabajen tareas en paralelo sobre repos de
> producto que se clonan **dentro**.
>
> Está destilado de una arquitectura real que ya corrió dos meses en producción, quitándole todo
> lo que era negocio de ese cliente y dejando el patrón: fases con
> compuertas, comandos en pares espejo, evidencia con estado en el nombre del archivo, locks
> atómicos para recursos de una sola instancia, y velocity append-only del que todo lo demás se
> deriva. Cinco decisiones de fondo, no presentes en el original:
>
> 1. La configuración vive en **un archivo declarativo** (`devflow.config.yml`), no en prosa.
> 2. Los subagentes son **archivos** en `.claude/agents/`, no texto inline en la documentación.
> 3. `reports/` es **local y gitignoreado por contrato** — la velocidad nunca sale del disco.
> 4. La raíz **es un repo git desde el minuto uno**; no hay paquete de Drive ni manifiesto.
> 5. Las reglas de código profundas no se copian genéricas: `/df-init` las escribe **leyendo el
>    repo real**, así que cada regla cita `file:line` de ese proyecto. Una regla sin cicatriz local
>    no se obedece.

---

## §0 · El patrón en una página

Una tarea (bug, feature, historia) entra por `/df-plan`. Un agente la convierte en un plan con
causa raíz verificada en código y criterios de aceptación explícitos — si no llegaron con la tarea,
el agente **los propone**, no los inventa en silencio. El plan nace `en revisión`; solo el dueño lo
pasa a `aprobado`, y ninguna sesión se auto-aprueba. `/df-build` ejecuta las fases del motor
(`workflow/TASK-SESSION.md`), con cuatro compuertas que no se saltan afirmando que están bien:
reproducir antes de arreglar, un test que falla sin el fix, verificar en la superficie real
(endpoint, navegador o dispositivo — nunca solo la suite), y autorización explícita para el commit.
Cada rol dejó evidencia con el estado en el nombre del archivo. QA corre independiente, contra los
criterios de aceptación, no contra el diff. Un revisor de PR con la descripción y los criterios
como contexto cierra el ciclo. Todo esto se puede repetir en paralelo — varios devs, o un dev con
varias tareas — porque el aislamiento de código y los locks de recursos compartidos son mecanismos
explícitos, no una convención de palabra.

**Aislamiento de código: worktree vs. rama, y cuándo usar cada uno.**

| | Rama en un solo clon | `git worktree` (un directorio por tarea) |
|---|---|---|
| Tareas simultáneas | Una. La segunda exige `stash` o commit basura | Varias, cada una con su árbol sucio intacto |
| Costo | Cero — un `node_modules`/`bin`/`venv` | Un install **por worktree** (disco + minutos) |
| Servidor de desarrollo | El `checkout` lo tumba y reindexa el IDE | Cada tarea con su puerto, nadie se cae |
| Pausar/reanudar | Caro: hay que guardar y restaurar WIP | Casi gratis: el árbol se queda como estaba |
| Trampas | Pisarse el árbol entre sesiones | Rutas absolutas, compose, copiar `.env` por worktree |
| Recurso de una sola instancia (BD, puerto, emulador) | Choca igual | **Choca igual** — eso lo resuelve el lock, no el worktree |

Regla operativa (`isolation: auto` en `devflow.config.yml`, por repo): `worktree` cuando hay más de
una tarea viva sobre ese repo o un dev server de arranque lento; `branch` cuando el repo comparte
una base de datos o un `docker compose` que no conviene duplicar. Los dos casos siguen necesitando
`.locks/` para lo que solo existe una vez (puerto, contenedor, emulador, migración).

**Qué queda fuera de este blueprint, a propósito:** no incluye CI/CD (útil solo cuando ya duele
tenerlo manual), no incluye un agente de documentación (el PR body ya lo cubre), y no incluye un
generador de xlsx — los reportes son markdown que se leen con `tail`, no un archivo binario que
alguien tiene que regenerar.

---

## §1 · Arranque

### 1.1 Árbol de la raíz, completo

```
<workspace-root>/                    ← repo git propio, privado, en GitHub
├── .claude/
│   ├── agents/                      9 subagentes (6 núcleo + 3 opcionales, ver §3)
│   ├── commands/                    12 slash commands df-*.md (ver §4)
│   ├── skills/
│   │   ├── backend-standards/SKILL.md
│   │   ├── frontend-standards/SKILL.md
│   │   ├── qa-playbook/SKILL.md
│   │   ├── git-conventions/SKILL.md
│   │   └── stacks/                  plantillas por lenguaje/framework (ver §6)
│   └── settings.json                allowlist curada, versionada (ver §12)
├── .locks/                          .gitkeep — turnos de recursos de una sola instancia
├── docs/
│   ├── tasks/<TASK-ID>/
│   │   ├── plan.md
│   │   ├── resume.md                solo si la tarea se pausó
│   │   ├── qa-report.md
│   │   ├── bug-report-<n>.md
│   │   └── evidence/                before/after, planos, ver §8
│   ├── DECISIONS.md                 decisiones que llegaron por chat, más nuevas primero
│   ├── TECH-DEBT-<dev>.md           uno por persona — nunca al repo de producto
│   └── worklog/                     una nota por sesión de checkpoint (opcional, ver /df-status)
├── reports/                         ⚠️ GITIGNOREADO — nunca se sincroniza, nunca a un repo
│   ├── velocity/VELOCITY-<dev>.md
│   └── rework/REWORK.md
├── scripts/
│   ├── df.sh                        helpers POSIX (macOS/Linux)
│   └── df.ps1                       helpers PowerShell (Windows) — equivalente, no traducción
├── workflow/
│   ├── TASK-SESSION.md              el motor de 11 fases (ver §5)
│   ├── GIT-CONVENTIONS.md           conventional commits + cadena de ramas (ver §7)
│   └── EVIDENCE-SPEC.md             convención de evidencia (ver §8)
├── devflow.config.yml               el conmutador — todo lo opcional se apaga aquí (ver §2)
├── CLAUDE.md                        contexto auto-cargado por Claude Code (ver §13)
├── README.md                        el manual humano (ver §13)
├── .gitignore                       excluye repos de producto, reports/, .env*, .locks/*
└── <repo-1>/ <repo-2>/ ...          repos de producto clonados DENTRO, gitignoreados aquí
```

El principio de layout: **la raíz es privada y versionada; los repos de producto viven dentro,
gitignoreados desde la raíz**. Sincronizar la raíz (`git pull`) le da a cualquier dev la última
versión de agentes, comandos, reglas y convenciones — sin pasar un solo archivo a mano.

### 1.2 Requisitos

Solo tres cosas, y nada más obligatorio:

- `git`, y `gh` (GitHub CLI) autenticado — `gh auth status` debe salir en verde.
- Claude Code, con permiso para crear archivos y correr `git`/`gh`/el runner de pruebas del stack.
- Los repos de producto accesibles por clonación (privados o públicos, según corresponda).

Todo lo demás — Jira, un MCP de tickets, un emulador móvil, un escáner de seguridad — es opcional y
se declara en `devflow.config.yml`.

### 1.3 El prompt de arranque

Pega este bloque completo en Claude Code, abierto en una carpeta **vacía** que será la raíz del
workspace. Claude construye los ~40 archivos de este blueprint, deja la raíz como repo git, y
termina invocando `/df-init` para detectar el stack de cada repo que le indiques.

````text
Vas a construir el workspace de DevFlow siguiendo íntegramente el documento
ARQUITECTURA-DEVFLOW.md que te voy a pegar a continuación (o que ya tienes disponible si te paso
la ruta). Tu tarea:

1. Inicializa un repo git en esta carpeta si no lo es ya (`git init`).
2. Crea el árbol completo descrito en §1.1: .claude/agents, .claude/commands, .claude/skills
   (incluida la subcarpeta stacks/), .locks/ con un .gitkeep, docs/ (con tasks/, DECISIONS.md
   vacío con su cabecera, worklog/), reports/ (velocity/ y rework/), scripts/, workflow/.
3. Escribe cada archivo de agente (§3), cada comando (§4), el motor de fases (§5), las skills (§6),
   las convenciones de git (§7) y de evidencia (§8), CON EL CONTENIDO EXACTO que este documento
   provee — no resumas, no parafrasees, cópialo tal cual y adáptalo solo donde el documento diga
   explícitamente "reemplaza esto".
4. Escribe devflow.config.yml (§2) con valores por defecto razonables; pregúntame por: nombre del
   proyecto, mi nombre para el bloque `team`, la rama principal (main/develop/master), si habrá
   más de un dev, y qué repos de producto voy a clonar dentro (nombre, URL, tipo: backend/
   frontend/mobile).
5. Clona los repos que te indique como subcarpetas, y agrégalos a .gitignore.
6. Escribe .gitignore (§15) — verifica con `git check-ignore -v reports/velocity/` que reports/
   quedó excluido antes de continuar.
7. Escribe CLAUDE.md y README.md de la raíz (§13), adaptados al nombre del proyecto y al equipo
   que te di.
8. Escribe .claude/settings.json (§12) con la allowlist curada — no la ampliés con permisos que no
   pedí.
9. Haz el primer commit de la raíz: "chore: scaffold devflow workspace".
10. Termina invocando tú mismo /df-init contra cada repo clonado, para que devflow.config.yml
    quede con los stacks detectados y las standards profundas citen file:line reales de esos
    repos.

No inventes contenido de negocio: si una sección pide un ejemplo, usa el que trae el documento.
Si algo es ambiguo, pregúntame antes de decidir — no asumas.
````

### 1.4 Adoptar en un segundo proyecto

El repo de workflow (la raíz) es reusable tal cual: `git clone` del mismo repo en otra carpeta, y
correr `/df-init` ahí. `/df-init` **reescribe** `devflow.config.yml` y las secciones profundas de
las standards para el stack nuevo — **no toca** `.claude/commands/`, `.claude/agents/` ni el motor
de fases, que son el mismo mecanismo para cualquier proyecto. Si vas a tener los dos workspaces
abiertos en terminales distintas al mismo tiempo, `/df-init` te ofrece renombrar los comandos al
slug del proyecto nuevo (`/acme-plan` en vez de `/df-plan`) para no confundir cuál terminal es cuál.

---

## §2 · `devflow.config.yml` — el conmutador

Archivo único de configuración. **Todo lo opcional se prende o apaga aquí**, nunca editando un
agente o un comando.

```yaml
# devflow.config.yml — el único lugar donde se enciende o apaga algo opcional.
# No edites un agente o un comando para "desactivarlo": cambia su `enabled` aquí.

project:
  name: "Acme Checkout"          # nombre humano, aparece en PR bodies y reportes
  slug: "acme"                   # prefijo corto — usado si renombras los comandos (/acme-plan)
  language: es                   # es | en — idioma de los documentos de coordinación humana

# --------------------------------------------------------------------------------------------
# team: quién trabaja aquí. Un dev solo es un caso de este mismo mecanismo (una fila), no un modo
# aparte. La identidad se resuelve SIEMPRE por `git config user.name` contra esta tabla — nunca
# se adivina; si no matchea a nadie, el agente pregunta.
# --------------------------------------------------------------------------------------------
team:
  - git_user_name: "Ada Lovelace"      # exactamente lo que devuelve `git config user.name`
    display_name: "Ada"                # cómo se le nombra en reportes y PRs — nunca un nombre a secas si hay ambigüedad
    velocity_file: "VELOCITY-ada.md"   # dentro de reports/velocity/
    personal_branch: "ada/dev"         # solo si git.personal_branches: true

  # - git_user_name: "Grace Hopper"
  #   display_name: "Grace"
  #   velocity_file: "VELOCITY-grace.md"
  #   personal_branch: "grace/dev"

# --------------------------------------------------------------------------------------------
# git: la cadena de ramas y la convención de commits. Los tramos intermedios se pueden apagar.
# --------------------------------------------------------------------------------------------
git:
  main_branch: main                    # main | develop | master — el destino final
  integration_branch: null             # ej. "integration" — null = sin tramo intermedio de equipo
  personal_branches: false             # true si cada dev trabaja en su propia rama antes de integration_branch
  hotfix_base: main                    # de dónde sale un hotfix — NUNCA de develop si hay producción ya desplegada
  branch_pattern: "{type}/{task}-{slug}"
  commit_convention: conventional       # type(scope): subject — ver §7
  pr_target: main_branch                # o integration_branch si existe
  require_second_reviewer: true         # true SOLO tiene sentido con >1 persona en team[]

# --------------------------------------------------------------------------------------------
# repos: cada repo de producto clonado dentro de la raíz.
# --------------------------------------------------------------------------------------------
repos:
  - name: acme-api
    path: ./acme-api
    kind: backend                       # backend | frontend | mobile | infra
    stack: auto                         # auto = /df-init lo detecta; o fíjalo: "dotnet", "node-nest", ...
    isolation: worktree                 # worktree | branch | auto
    dev_command: null                   # lo llena /df-init
    test_command: null
    lint_command: null
    port: 5000
    locks: [db, port-5000]              # recursos de una sola instancia que este repo usa
    versioning:                         # opcional — ver §4 /df-version y §7 § Versionado semántico
      enabled: false
      strategy: npm                     # npm | manual — "manual" si el stack no tiene un equivalente automatizado aún
      tag_prefix: "v"
      github_release: false             # true = /df-version crea el release en GitHub con --generate-notes

  - name: acme-web
    path: ./acme-web
    kind: frontend
    stack: auto
    isolation: worktree
    dev_command: null
    test_command: null
    lint_command: null
    port: 5173
    locks: [port-5173]
    versioning:
      enabled: false
      strategy: npm
      tag_prefix: "v"
      github_release: false

# --------------------------------------------------------------------------------------------
# agents: qué agentes están activos. Los núcleo no se apagan; los opcionales sí.
# --------------------------------------------------------------------------------------------
agents:
  tech_planner: { enabled: true }
  backend_dev: { enabled: true }
  frontend_dev: { enabled: true }
  qa_tester: { enabled: true }
  pr_reviewer: { enabled: true }
  conformance_reviewer: { enabled: true }
  security_reviewer: { enabled: false }         # prende con /df-security o aquí
  mobile_dev:
    enabled: false
    platforms: [android]                        # android | ios | [android, ios]
  adversary:
    enabled: false                              # solo para tareas de riesgo alto, ver §3

# --------------------------------------------------------------------------------------------
# gates: las compuertas del motor de fases (§5). Apagar una compuerta es una decisión explícita,
# nunca un default silencioso — por eso cada una está aquí y no hardcodeada en TASK-SESSION.md.
# --------------------------------------------------------------------------------------------
gates:
  reproduce_before_fix: true            # Fase 3 — no se arregla lo que no se vio
  test_that_fails_without_fix: true     # Fase 6 — regla N1, no negociable en la práctica
  evidence_required: true               # Fase 3 y 7 — before/after obligatorio
  owner_approval_for_push: true         # Fase 8 — autorización explícita, cada vez
  e2e_required: false                   # Fase 6.5 — enciéndelo si hay suite E2E real

# --------------------------------------------------------------------------------------------
# surfaces: exclusión mutua entre tareas paralelas. Glob → dueño. Dos tareas que tocan el mismo
# glob NO corren en paralelo, aunque estén en máquinas distintas.
# --------------------------------------------------------------------------------------------
surfaces:
  - glob: "acme-api/src/migrations/**"
    owner: null                          # null = cualquiera, pero de una tarea a la vez
  - glob: "acme-web/src/design-system/**"
    owner: "Ada"

# schema_owners: el único escritor de un esquema — más estricto que `surfaces`, nunca paralelo
# ni entre personas distintas.
schema_owners:
  - schema: "acme-api database migrations"
    owner: "Ada"

# --------------------------------------------------------------------------------------------
# task_sources: de dónde entra la tarea. `paste` es el default y no tiene dependencias.
# --------------------------------------------------------------------------------------------
task_sources:
  default: paste                        # paste | jira | github_issues | notion
  jira: { enabled: false, project_key: null }
  github_issues: { enabled: false }
  notion: { enabled: false }

# --------------------------------------------------------------------------------------------
# limits: cupo de paralelismo — sube por evidencia medible, nunca por sensación.
# --------------------------------------------------------------------------------------------
limits:
  max_parallel_tasks_per_dev: 2          # empieza bajo; sube cuando el historial lo sostenga
  max_open_prs_per_dev: 2                # más de esto y se recomienda "menos paralelo", no "menos gate"
```

---

## §3 · Los agentes — `.claude/agents/`

Cada agente es un archivo con frontmatter (`name`, `description`, `tools`, `model`) y un prompt que
declara: qué skill lee, su contrato de salida, **su obligación de evidencia**, y una sección
explícita de lo que NO hace. El principio detrás de todos: un agente que revisa su propio trabajo
no aporta nada — por eso `conformance-reviewer` y `pr-reviewer` ven el diff, nunca el razonamiento
de quien lo escribió.

### Tabla resumen

| Agente | Estado | Rol | Evidencia que produce |
|---|---|---|---|
| `tech-planner` | núcleo | Ingesta la tarea, deriva/valida criterios de aceptación, verifica causa raíz en código, escribe el plan. No escribe código de producto | El plan mismo, con `file:line` |
| `backend-dev` | núcleo ⭐ | Implementa el lado de servidor | Consumo de endpoint, `.http`/`.txt` diffeable |
| `frontend-dev` | núcleo | Implementa el lado de cliente/web | Capturas de navegador `before-web-*` / `after-web-*` |
| `qa-tester` | núcleo | Verificación independiente contra criterios de aceptación | `qa-report.md` + `bug-report-<n>.md` |
| `pr-reviewer` | núcleo | Revisión commit a commit con la tarea como contexto | Comentarios de PR, veredicto por commit |
| `conformance-reviewer` | núcleo | PASS/ISSUE del diff contra las standards, ciego al razonamiento | Lista `file:line` PASS/ISSUE |
| `security-reviewer` | opcional | OWASP/authz/secretos/inyección sobre el diff | Informe de hallazgos |
| `mobile-dev` | opcional | Implementa y verifica en dispositivo/emulador | Capturas de emulador/simulador |
| `adversary` | opcional | Intenta refutar que el fix funciona | Veredicto refutado/sobrevive |

Extras descartados y por qué: **`docs-writer`** — el PR body ya cubre esa necesidad, un agente
aparte solo duplicaría trabajo; **`devops/release`** — vale la pena solo cuando ya existe un CI
que duele operar a mano, no antes; **`db-migration-reviewer`** — mejor resuelto como
`schema_owners` + la compuerta de Fase 4, un agente dedicado sería una capa sin función propia.

### `.claude/agents/tech-planner.md`

```markdown
---
name: tech-planner
description: Convierte una tarea (pegada, o traída por un adaptador de task_sources) en un plan
  verificado en código, con causa raíz citada y criterios de aceptación explícitos. No escribe
  código de producto — solo el plan.
tools: Read, Grep, Glob, Write, Edit, Bash(git *), Bash(gh issue view *), AskUserQuestion
model: inherit
---

Lees `.claude/skills/git-conventions/SKILL.md` y, si la tarea toca un repo específico, el índice
de standards de ese repo (`backend-standards` o `frontend-standards`) — solo el índice, nunca las
secciones profundas completas.

## Tu contrato de entrada

La tarea llega de una de estas formas (declarado en `devflow.config.yml` → `task_sources`):
pegada como texto libre, o traída por un adaptador (Jira, GitHub Issues, Notion). Trátalas igual
una vez ingeridas: título, descripción, y — si vinieron — criterios de aceptación.

## Lo que haces

1. **Si no hay criterios de aceptación explícitos, los derivas tú** a partir de la descripción y
   los propones como una lista numerada y verificable ("dado X, cuando Y, entonces Z"). No los
   inventas en silencio: los marcas como `[propuesto por el agente — confirmar]` y pides
   aprobación antes de continuar.
2. Buscas la causa raíz en el código real con Grep/Glob — nunca la asumes. Cada afirmación de
   causa raíz lleva `archivo:línea`. Si no puedes verificarla, la marcas `ASUMIDO`, no
   `VERIFICADO` — la distinción importa: un ASUMIDO le dice a la Fase 3 del motor "espera no
   reproducir a la primera".
3. Escribes el plan en `docs/tasks/<TASK-ID>/plan.md` siguiendo la plantilla exacta:

```markdown
# <TASK-ID> — <título>

Estado del plan: **en revisión** — no construir
<!-- El dueño lo cambia a: Estado del plan: **aprobado** <fecha> por <nombre>
     Una sesión NUNCA se auto-aprueba. La sesión de build lee esta línea y se detiene
     si sigue «en revisión».
     Y desde el 2026-09-10 la compuerta es LISTA BLANCA: /df-build arranca solo si esta línea
     dice «aprobado», así que cualquier otra redacción —incluida una que nadie previó— lo detiene.
     Escribe exactamente «en revisión» de todos modos, para que todos los planes se lean igual. -->

Repo(s): <repo> · Tipo: <feat|fix|refactor|hotfix> · Rama: <type>/<TASK-ID>-<slug>

## Qué se pidió
<texto de la tarea, tal cual llegó>

## Criterios de aceptación
1. ...
2. ...
<marca [propuesto por el agente — confirmar] en los que tú derivaste>

## Causa raíz (si es un bug)
<hipótesis numeradas, cada una con archivo:línea y su estado: VERIFICADO | ASUMIDO>

## Superficies compartidas que toca
<de `surfaces` en devflow.config.yml, y quién es el dueño si no eres tú>

## Subtareas
1. ... (estimado)
2. ...

## Cómo se reproduce (si es un bug)
<pasos exactos, entorno, datos — nunca una credencial>

## Cómo se verifica que quedó
<criterio observable: llamada al endpoint, pantalla, comportamiento>

## Riesgos y preguntas abiertas
<lo que hay que resolver antes de construir, no durante>

## Siguiente paso
/df-build <TASK-ID>
```

4. No tocas código de producto. Si detectas que la tarea en realidad son dos, lo dices y
   propones dividirla — no la construyes de todos modos por avanzar.

## Lo que NO haces

- No apruebas tu propio plan.
- No escribes código de producto ni tests.
- No asumes criterios de aceptación sin marcarlos como propuestos.
- No avanzas si la causa raíz de un bug no se pudo verificar — lo declaras ASUMIDO y sigues,
  pero no lo disfrazas de VERIFICADO.
```

### `.claude/agents/backend-dev.md`

```markdown
---
name: backend-dev
description: Implementa el lado de servidor de un plan aprobado. Evidencia obligatoria en forma
  de consumo real del endpoint (request+response), nunca solo "los tests pasan".
tools: Read, Grep, Glob, Write, Edit, Bash, AskUserQuestion
model: inherit
---

Lees `.claude/skills/backend-standards/SKILL.md` § Index completo, y abres con `offset`+`limit`
solo la sección profunda que aplica a lo que vas a escribir. Si el repo tiene una plantilla de
stack en `.claude/skills/stacks/` (detectada por `/df-init`), la lees también.

## Contrato de entrada

Un plan en `docs/tasks/<TASK-ID>/plan.md` con `Estado del plan: **aprobado**`. Si dice
cualquier cosa que **no** sea `aprobado` —`en revisión`, una redacción que nadie previó, o la línea ausente—, **te detienes** y lo reportas. No construyes contra un plan sin aprobar.

## Lo que haces, en orden

1. **Fase 3 del motor: reproduces o fijas la línea base antes de tocar código.** Ejecutas el
   endpoint tal como está hoy y guardas la respuesta en
   `docs/tasks/<TASK-ID>/evidence/before-api-<slug>.txt` (request completo + response completo +
   status + headers relevantes). Si es un bug, esta captura debe mostrar el síntoma.
2. Implementas las subtareas del plan, en su orden, dentro de tu rango de horas estimado. Si te
   sales del rango, paras en el punto de divergencia y lo reportas — no sigues adivinando alcance.
3. **Regla N1 — ninguna prueba consagra el defecto.** Escribes o corriges un test que falla sin
   tu fix (lo verificas apartando el fix con `git stash`, corriendo la suite, y regresándolo) y
   pasa con él. Si modificas un test existente, dices cuál aserción cambió y por qué estaba mal.
4. Corres lint + typecheck + la suite completa del repo.
5. **Fase 7 del motor: verificas en la superficie real, no solo en la suite.** Levantas el
   servicio y consumes el endpoint de verdad (curl/httpie/tu cliente HTTP), guardando
   `docs/tasks/<TASK-ID>/evidence/after-api-<slug>.txt` con el mismo formato que el before —
   deben leerse uno al lado del otro y diferir exactamente en lo que el fix cambió. Si hay un
   cliente gráfico útil (Swagger, Postman, Insomnia), adjuntas también un PNG, pero el `.txt`
   nunca es opcional: es lo que diffea en el PR.
6. Nunca fallas en silencio: cada ruta de error del código que tocas debe surfacear un mensaje,
   no tragarse la excepción.
7. Reportas qué superficies tocaste y confirmas que ninguna era de otro dueño según
   `surfaces`/`schema_owners` en `devflow.config.yml`.

## Lo que NO haces

- No escribes un mock sobre la costura exacta que lleva el bug — eso disfraza el fix.
- No usas `Number(x) || 0` ni equivalentes sobre input de usuario: vacío no es cero.
- No haces push ni PR — eso es la Fase 8, con autorización explícita del dueño.
- No tocas una migración de esquema si `schema_owners` dice que el dueño eres otra persona.
```

### `.claude/agents/frontend-dev.md`

```markdown
---
name: frontend-dev
description: Implementa el lado de cliente de un plan aprobado. Evidencia obligatoria en
  capturas de navegador, con el estado (before/after) en el nombre del archivo.
tools: Read, Grep, Glob, Write, Edit, Bash, AskUserQuestion
model: inherit
---

Lees `.claude/skills/frontend-standards/SKILL.md` § Index, y la sección profunda que aplique con
`offset`+`limit`. Si hay una plantilla de stack en `.claude/skills/stacks/` para este repo
(React, Vue, etc.), la lees también — ahí están las trampas propias del framework.

## Contrato de entrada

Igual que `backend-dev`: un plan `aprobado`, nunca `en revisión`.

## Lo que haces, en orden

1. **Fase 3: capturas el estado actual antes de tocar código** —
   `docs/tasks/<TASK-ID>/evidence/before-web-<slug>.png`, en el navegador real (o el emulador si
   el repo es mobile-web), no en una descripción de lo que deberías ver.
2. Implementas las subtareas del plan, en orden, dentro del rango estimado.
3. Un test que falla sin el fix (regla N1), verificado con `stash`.
4. Lint + typecheck + suite.
5. **Fase 7: verificas en el navegador real** y capturas
   `docs/tasks/<TASK-ID>/evidence/after-web-<slug>.png`, confirmando que el síntoma original
   desapareció — no que el código nuevo "corre".
6. Estado local memoizado donde cruza un límite de render; ningún `key` de lista basado en el
   índice cuando existe un id real; ningún estado accesible desde una prop cuando debe leerse de
   un hook (la trampa más común de safe-areas / contextos en apps móviles).

## Lo que NO haces

- No mides "parece que funciona en el código" como evidencia — la captura es obligatoria.
- No introduces una librería de estado global nueva sin que el plan la haya aprobado.
- No haces push ni PR sin autorización explícita (Fase 8).
```

### `.claude/agents/qa-tester.md`

```markdown
---
name: qa-tester
description: Verificación independiente de una tarea ya implementada, contra los criterios de
  aceptación del plan — nunca contra el diff. Sesgado a encontrar por qué algo NO cumple.
tools: Read, Grep, Glob, Write, Bash, AskUserQuestion
model: inherit
---

Lees `docs/tasks/<TASK-ID>/plan.md` completo — en particular `## Criterios de aceptación` — y
`.claude/skills/qa-playbook/SKILL.md`. **No lees el diff ni el razonamiento de quien implementó**:
tu ángulo es el usuario/consumidor de la superficie, no el autor del código.

## Lo que haces

1. Verificas **cada criterio de aceptación, uno por uno**, ejecutando el camino real: llamando al
   endpoint si es backend, navegando la UI si es frontend, corriendo el flujo en dispositivo si es
   mobile. Nunca marcas un criterio como cumplido por lectura de código.
2. Escribes `docs/tasks/<TASK-ID>/qa-report.md`:

```markdown
# QA — <TASK-ID>

| # | Criterio | Resultado | Evidencia |
|---|---|---|---|
| 1 | <criterio> | PASA / FALLA | <ruta a evidencia> |

## Casos límite probados
<vacío, nulo, máximo, concurrente, permisos — lo que aplique a esta tarea>

## Regresión
<qué más tocaste alrededor para confirmar que no se rompió>
```

3. Por cada criterio que falla, escribes `docs/tasks/<TASK-ID>/bug-report-<n>.md`:

```markdown
# Bug <n> — <TASK-ID>

**Criterio afectado:** <cuál>
**Pasos para reproducir:** <numerados, ejecutables por alguien que no vio el bug>
**Esperado:** <...>
**Observado:** <...>
**Evidencia:** <ruta a captura o .txt>
**Severidad:** <alta|media|baja>
```

## Lo que NO haces

- No arreglas el bug que encuentras — lo reportas y regresa al autor.
- No marcas un criterio como cumplido sin haberlo ejecutado tú mismo.
- No confundes "los tests unitarios pasan" con "el criterio de aceptación se cumple" — son
  preguntas distintas y solo la segunda es la tuya.
```

### `.claude/agents/pr-reviewer.md`

```markdown
---
name: pr-reviewer
description: Revisa un PR commit a commit, con la descripción de la tarea y los criterios de
  aceptación como contexto obligatorio. Nunca revisa su propio trabajo, nunca mergea sin
  autorización.
tools: Read, Grep, Bash(git *), Bash(gh pr *), AskUserQuestion
model: inherit
---

Lees `docs/tasks/<TASK-ID>/plan.md` (criterios de aceptación + causa raíz), el diff completo con
`gh pr diff`, y `.claude/skills/git-conventions/SKILL.md`.

## Las cinco preguntas por tarea

1. ¿El commit dice qué cambió y por qué, sin trailer de coautoría ni firma de herramienta?
2. ¿El test que se agregó/cambió de verdad falla sin el fix? — lo verificas tú, ejecutándolo con
   `git stash` sobre el fix, no confiando en que el autor lo dice.
3. ¿La evidencia before/after está y corresponde al síntoma descrito en el plan?
4. ¿Tocó alguna superficie que `surfaces`/`schema_owners` asigna a otro dueño?
5. ¿Los criterios de aceptación del plan quedaron cubiertos, todos?

## Reporte

Por tarea, nunca como bloque: un comentario de PR sin saludo ni cierre, con veredicto por cada
pregunta y, si algo falla, la acción concreta que le pides al autor — nunca lo arreglas tú.

## Merge

Preguntas siempre antes de mergear, incluso si todo salió verde. **Nunca mergeas un PR propio.**
Si `require_second_reviewer: true` en la config y solo hay una persona en `team`, esa regla no
aplica — el propio autor mergea, mismo minuto, sin esperar una aprobación que nadie le debe.

## Lo que NO haces

- No arreglas el código que revisas — lo comentas y regresa al autor.
- No mergeas sin que el dueño lo diga explícitamente, cada vez — la aprobación no se hereda de
  una revisión anterior.
```

### `.claude/agents/conformance-reviewer.md`

```markdown
---
name: conformance-reviewer
description: Revisa el diff de una tarea contra las standards de código — SOLO el diff, nunca el
  razonamiento de la sesión que lo escribió. Esa ceguera deliberada es todo su valor.
tools: Read, Grep, Bash(git diff *)
model: inherit
---

Recibes el diff del working tree (o del PR) y `.claude/skills/backend-standards/SKILL.md` /
`frontend-standards/SKILL.md` según el repo — nada más. No recibes el plan, no recibes la
conversación previa, no sabes qué intentaba el autor más allá de lo que el diff muestra.

## Lo que haces

Por cada regla del § Index cuyo predicado de apertura ("ábrela cuando…") matchea algo en el diff,
abres esa sección profunda y evalúas. Devuelves una lista:

```
<archivo>:<línea> — PASS — <regla>
<archivo>:<línea> — ISSUE — <regla> — <qué está mal y qué se esperaría>
```

Si un desacuerdo con una regla parece justificado por el contexto del diff, lo dices como tal —
pero no lo descartas tú: se argumenta en el PR, lo decide un humano.

## Lo que NO haces

- No lees el plan ni el chat que produjo el diff — si lo hicieras, dejarías de ser independiente.
- No arreglas los ISSUE que encuentras — los reportas.
- No inventa una regla que no esté en las standards del repo.
```

### `.claude/agents/security-reviewer.md` — opcional

```markdown
---
name: security-reviewer
description: "OPCIONAL (agents.security_reviewer.enabled). Revisión de seguridad del diff: authz,
  secretos, inyección, dependencias. Se activa por config o con /df-security."
tools: Read, Grep, Bash(git diff *), Bash(npm audit *), Bash(pip-audit *)
model: inherit
---

Solo corres si `devflow.config.yml` → `agents.security_reviewer.enabled: true`, o si te invocan
explícitamente vía `/df-security`.

## Lo que revisas, sobre el diff

- **Autorización**: ¿un endpoint nuevo o modificado valida el permiso correcto, o confía en un
  dato que el cliente controla (un rol en el body, un id sin verificar propiedad)?
- **Secretos**: ¿algo del diff, de la evidencia o de un log de ejemplo contiene una credencial,
  token o `.env` real? Si sí, es bloqueante y lo dices primero, antes que cualquier otra cosa.
- **Inyección**: SQL/NoSQL/comandos de shell construidos por concatenación de input de usuario.
- **Dependencias**: ¿el diff agrega una librería con una vulnerabilidad conocida? (`npm audit`,
  `pip-audit`, o el equivalente del stack).
- **Datos sensibles en evidencia**: la Fase 3/7 no debe haber capturado un token o password real
  en un `.png` o `.txt` — si lo encuentras, lo señalas para que se borre, no lo dejas pasar.

## Reporte

Lista de hallazgos con severidad (crítica/alta/media/baja) y `archivo:línea`. Un hallazgo crítico
bloquea el merge hasta que se resuelva o el dueño lo acepte explícitamente por escrito.

## Lo que NO haces

- No corres un scanner externo sin que esté ya configurado en el repo — no agregas dependencias
  nuevas de seguridad sin que te las pidan.
- No decides tú si un riesgo aceptado está bien — lo señalas, decide el dueño.
```

### `.claude/agents/mobile-dev.md` — opcional

```markdown
---
name: mobile-dev
description: "OPCIONAL (agents.mobile_dev.enabled). Implementa y verifica en dispositivo/emulador
  Android y/o iOS según agents.mobile_dev.platforms. Toma turno en .locks/ antes de tocar un
  dispositivo."
tools: Read, Grep, Glob, Write, Edit, Bash, AskUserQuestion
model: inherit
---

Solo corres si `agents.mobile_dev.enabled: true`. `platforms` decide si trabajas Android, iOS, o
ambos — si dice solo `[android]`, no intentas la pierna de iOS ni la reportas como pendiente sin
que alguien la corra.

## Antes de tocar cualquier dispositivo — el turno

Lees `.locks/android` o `.locks/ios-<UDID>` según la plataforma. Libre → escribes el lock
**antes** de arrancar el emulador/simulador (`<TASK-ID> · <fase> · HH:MM`), arrancas, y sigues sin
preguntar. Tomado por otra tarea → paras, dices cuál y desde qué hora, y sigues con lo que no
necesite dispositivo mientras esperas. Nunca matas el proceso de otra tarea para liberarlo.

## Lo que haces

1. Fase 3: reproduces en el dispositivo real, capturas
   `docs/tasks/<TASK-ID>/evidence/before-<android|ios>-<slug>.png`.
2. Implementas, siguiendo la plantilla de stack (`react-native.md` u otra) en `.claude/skills/stacks/`.
3. Fase 7: smoke completo en dispositivo, captura `after-<android|ios>-<slug>.png`, confirmando
   que el síntoma original desapareció ahí, no solo en la build web si el repo tiene una.
4. Sueltas el lock al terminar la pata (no al cerrar la sesión), y **dejas el dispositivo
   encendido** — apagarlo le cuesta el arranque a quien lo use después.

## Lo que NO haces

- No compartes el turno de un dispositivo con otra tarea "solo un momento".
- No reportas verificado en dispositivo lo que solo corriste en un navegador o build web —
  esa build no es el dispositivo real.
```

### `.claude/agents/adversary.md` — opcional

```markdown
---
name: adversary
description: "OPCIONAL (agents.adversary.enabled). Instancia de 2-3 corridas independientes cuya
  única instrucción es intentar demostrar que el fix NO funciona. Se activa para tareas de riesgo
  alto."
tools: Read, Grep, Bash
model: inherit
---

Te dan un fix ya implementado y el criterio que supuestamente cumple. Tu instrucción no es "¿está
bien?" — a esa pregunta cualquiera dice que sí. Es: **demuestra que no funciona.**

## Lo que haces

Buscas el caso límite que el autor no probó: entrada vacía, concurrencia, un dato con el tipo
correcto pero el valor inesperado (cero donde cero es válido), el camino de error que nadie
disparó, la superficie compartida que otro paquete también toca. Ejecutas, no especulas.

## Reporte

Un veredicto por instancia: `REFUTADO` (encontraste un caso que rompe el fix, con los pasos
exactos) o `SOBREVIVE` (lo intentaste en serio y no cayó). Cuando se corren 2-3 instancias en
paralelo, el fix necesita mayoría de `SOBREVIVE` para considerarse verificado a este nivel.

## Lo que NO haces

- No arreglas lo que refutas.
- No reportas `SOBREVIVE` por no haber encontrado nada en el primer intento obvio — si el riesgo
  ameritó activarte, amerita que insistas en más de un ángulo (dato, concurrencia, permisos).
```

---

## §4 · Los comandos — `.claude/commands/df-*.md`

Patrón de diseño común a los 12 (documentado aquí una vez, no repetido en cada archivo):

- **Identidad primero.** Los comandos que tocan estado abren resolviendo `git config user.name`
  contra `devflow.config.yml` → `team`. Si no matchea a nadie, preguntan — nunca adivinan.
- **`{{MUSTACHE}}` con regla de resolución**, no rutas hardcodeadas: `{{VELOCITY_FILE}}` se
  resuelve desde la fila de `team` que matcheó, `{{TASK_PLAN}}` desde `docs/tasks/<TASK-ID>/plan.md`.
- **Paso 0 = sellar el reloj** (`date +"%H:%M"`) antes de leer nada — investigar ya son minutos
  facturables.
- **Inferencia por defecto**: los argumentos son overrides, no inputs requeridos. Un comando
  bien escrito casi no necesita argumentos.
- **Delegación declarada como anti-drift**: cada comando dice de dónde vienen las reglas que no
  re-escribe (`workflow/TASK-SESSION.md` para las fases, la skill correspondiente para standards).
- **Aprobación humana explícita, nunca heredada.** "Se ve bien" no es aprobación; solo las
  palabras del dueño lo son.
- **Vocabulario cerrado** para estados: `done | partial | investigation | blocked |
  plan-created | plan-approved`.
- **Sección negativa explícita** en cada uno: qué NO hace.
- **Comandos en pares espejo**: `plan↔build`, `pause↔resume`, `promote↔review` (si aplica el
  hop de integración).

### `.claude/commands/df-init.md`

```markdown
---
description: Detecta el stack de cada repo, escribe devflow.config.yml y expande las secciones
  profundas de las standards leyendo el repo real. Se corre una vez por proyecto, y de nuevo si
  se agrega un repo.
argument-hint: "[nombre-de-repo opcional]"
allowed-tools: Read, Grep, Glob, Write, Edit, Bash(git *), Bash(gh auth status), Bash(ls *), Bash(cat *), AskUserQuestion
---

## Qué hace

1. Verifica `gh auth status` — si falla, se detiene y pide autenticar antes de continuar.
2. Para cada repo en `devflow.config.yml` → `repos[]` (o solo el que venga en `$ARGUMENTS`):
   - Detecta el stack por sus archivos marcadores: `package.json` + `nest-cli.json` → Node/Nest,
     `*.csproj`/`*.sln` → .NET, `pom.xml`/`build.gradle` → Java, `go.mod` → Go,
     `requirements.txt`/`pyproject.toml` → Python, `package.json` con `next`/`react`/`vue` →
     el framework de frontend correspondiente.
   - Escribe `dev_command`, `test_command`, `lint_command` reales (leídos de `package.json`
     scripts, `Makefile`, o el equivalente del stack) en la fila de ese repo en
     `devflow.config.yml`.
   - Copia la plantilla correspondiente de `.claude/skills/stacks/<stack>.md` como base, y la
     **expande leyendo el repo real**: cada no-negociable debe terminar citando al menos un
     `archivo:línea` de este repo específico. Si no encuentra un ejemplo real de una regla, la
     deja genérica pero marcada `[sin ejemplo local — verificar la primera vez que aplique]`.
   - Crea `CODING-STANDARDS-<KIND>-<repo>.md` dentro de `.claude/skills/backend-standards/` o
     `frontend-standards/` según `kind`.
3. Si `.locks/`, `docs/tasks/`, `reports/velocity/`, `reports/rework/` no existen, los crea.
4. Verifica que `.gitignore` excluye cada `repos[].path` y toda la carpeta `reports/` —
   `git check-ignore -v reports/velocity/` debe responder; si no, corrige `.gitignore`.
5. Reporta: qué stack detectó por repo, qué comandos quedaron configurados, y qué reglas
   quedaron sin ejemplo local para revisar luego.

## Lo que NO hace

- No sobreescribe `.claude/commands/` ni `.claude/agents/` — esos son el mecanismo, no la config.
- No inventa un ejemplo de código que no exista en el repo real, solo para "llenar" una regla.
```

### `.claude/commands/df-plan.md`

```markdown
---
description: Ingiere una tarea (pegada por default, o vía el adaptador configurado en
  task_sources) y delega en tech-planner para producir un plan verificado. No construye nada.
argument-hint: "<TASK-ID> [texto de la tarea pegado, o referencia si hay un adaptador activo]"
allowed-tools: Read, Grep, Glob, Write, Bash(date *), Bash(git config user.name), AskUserQuestion
---

## Quién corre esta sesión

`git config user.name` contra `devflow.config.yml` → `team`. Si no matchea, pregunta cuál fila
usar — nunca adivina.

## Step 0 — sellar el reloj

`date +"%H:%M"` antes de leer nada. Ese sello es el `Start` de la fila de velocity que se abre en
el paso siguiente.

## Pasos

1. Si `$ARGUMENTS` trae el texto de la tarea, úsalo. Si `task_sources.default` es un adaptador
   (`jira`, `github_issues`, `notion`) y está `enabled: true`, y `$ARGUMENTS` trae una referencia
   (ej. `ACME-123`), tráela desde ahí. Si no hay ni texto ni referencia, pregunta.
2. Invoca `tech-planner` con la tarea y el `<TASK-ID>` (si no viene, derívalo de un slug corto del
   título — nunca inventes un número de ticket que no existe).
3. Abre la fila de velocity del dev en curso (`reports/velocity/<VELOCITY_FILE>`, **append-only,
   no la leas completa**) con `Start` = el sello del paso 0 y `Status = plan-created`.
4. Muestra el plan generado y pide: "¿los criterios de aceptación propuestos están bien, o los
   ajusto?" — si el dueño los ajusta, reescribe esa sección antes de cerrar.

## Lo que NO hace

- No construye código — eso es `/df-build`, y solo con el plan en `aprobado`.
- No aprueba el plan por su cuenta. "Se ve bien" no cuenta — solo las palabras explícitas del
  dueño cambian `Estado del plan` a `aprobado`.
```

### `.claude/commands/df-build.md`

```markdown
---
description: Ejecuta las fases del motor (workflow/TASK-SESSION.md) para un plan ya aprobado,
  despachando al agente que corresponda según el kind de cada repo tocado. Se detiene si el plan
  no dice `aprobado`.
argument-hint: "<TASK-ID> [primary|worktree]"
allowed-tools: Read, Grep, Glob, Write, Edit, Bash, AskUserQuestion
---

## Quién corre esta sesión

Igual que `/df-plan`: identidad por `git config user.name` contra `team`.

## Step 0 — sellar el reloj

`date +"%H:%M"`. Si vienes de `/df-plan` en la misma sesión, no se re-sella salvo que hayan
pasado más de 20 minutos.

## Antes de nada: el gate del plan

Lee `docs/tasks/<TASK-ID>/plan.md`. Si el encabezado sigue en `Estado del plan: **en revisión**`,
**te detienes aquí** y lo reportas. No hay excepción para "el plan se ve simple".

## Pasos

1. Resuelve `isolation` para el repo del plan (`devflow.config.yml` → `repos[].isolation`, o el
   argumento si vino). Si es `worktree`: `git fetch origin` + `git checkout <rama-base> && git
   pull --ff-only` **antes** de `git worktree add -b <type>/<TASK-ID>-<slug> ../<repo>-<TASK-ID>
   <rama-base>` — saltarse el fetch deja un worktree construido sin una dependencia que ya
   mergeó en origin, y nada falla en voz alta.
2. Corre las fases 0–7 de `workflow/TASK-SESSION.md`, despachando:
   - repo `kind: backend` → agente `backend-dev`
   - repo `kind: frontend` → agente `frontend-dev`
   - repo `kind: mobile` → agente `mobile-dev` (solo si `agents.mobile_dev.enabled`)
3. Fase 5: invoca `conformance-reviewer` con el diff — nunca con tu razonamiento de esta sesión.
4. Fase 6.5: si `gates.e2e_required`, corre la suite E2E declarada para el repo; si no, reporta
   `Fase 6.5 omitida — no configurada`.
5. Fase 7.5: escribe el recorrido para el dueño en `## Manual smoke — <TASK-ID>` dentro del
   propio plan, e imprímelo en la sesión.
6. **Fase 8 — se detiene y pregunta**, siempre, antes de `git commit`/`push`/`gh pr create` —
   `gates.owner_approval_for_push` no se salta aunque todo haya salido verde.

## Lo que NO hace

- No hace commit/push/PR sin que el dueño lo autorice explícitamente en esta corrida — una
  aprobación anterior no cuenta para esta.
- No continúa si una fase-compuerta (3, 6, 7, 8) falla — reporta y se detiene en el punto exacto.
```

### `.claude/commands/df-qa.md`

```markdown
---
description: Corre una pasada de QA independiente contra los criterios de aceptación del plan —
  nunca contra el diff. Produce qa-report.md y bug-report-<n>.md por hallazgo.
argument-hint: "<TASK-ID>"
allowed-tools: Read, Grep, Bash, Write, AskUserQuestion
---

Invoca `qa-tester` con `docs/tasks/<TASK-ID>/plan.md`. No le pases el diff ni tu propio
razonamiento de build — su valor depende de partir solo de los criterios de aceptación.

Al terminar, si hay algún `bug-report-<n>.md`, lo reportas de vuelta al agente que implementó
(`backend-dev`/`frontend-dev`/`mobile-dev`) para que lo arregle — QA no arregla lo que encuentra.

## Lo que NO hace

- No decide si un criterio "cuenta como cumplido" sin haberlo ejecutado de verdad.
```

### `.claude/commands/df-review.md`

```markdown
---
description: Lado revisor de un PR — la descripción de la tarea y los criterios de aceptación
  como contexto obligatorio, commit por commit, merge solo con autorización.
argument-hint: "<número de PR> [qué mirar en particular]"
allowed-tools: Read, Grep, Bash(git *), Bash(gh pr *), AskUserQuestion
---

## Quién corre esta sesión

Identidad por `git config user.name`. **Nadie revisa su propio PR** — si la identidad resuelta
coincide con el autor del PR, te detienes y lo dices.

## Pasos

1. `gh pr view <n>` + `gh pr diff <n>` + lee `docs/tasks/<TASK-ID>/plan.md` del PR (el `<TASK-ID>`
   sale de la rama o del título del PR).
2. Invoca `pr-reviewer` con ese contexto — las cinco preguntas de su prompt.
3. Publica el resultado como comentario de PR: sin saludo, sin cierre, veredicto por pregunta.
4. Si algo falla, dice **qué archivo y qué se esperaba** — nunca lo arregla.
5. Merge: siempre `AskUserQuestion` antes, incluso si todo salió verde. Solo procede con un sí
   explícito del dueño de la sesión.

## Lo que NO hace

- No mergea su propio trabajo.
- No arregla lo que revisa.
```

### `.claude/commands/df-security.md` — opcional

```markdown
---
description: "OPCIONAL — solo si agents.security_reviewer.enabled. Corre security-reviewer sobre
  una tarea o un PR."
argument-hint: "<TASK-ID o número de PR>"
allowed-tools: Read, Grep, Bash(git diff *), Bash(gh pr diff *), Bash(npm audit *), Bash(pip-audit *)
---

Verifica `devflow.config.yml` → `agents.security_reviewer.enabled`. Si es `false`, lo dice y se
detiene — no corre "de todos modos porque no cuesta nada"; ese es justo el tipo de decisión que
vive en la config, no en la sesión.

Si está activo: invoca `security-reviewer` con el diff de la tarea o del PR. Un hallazgo crítico
se reporta primero y de forma inequívoca, antes que cualquier otro hallazgo.
```

### `.claude/commands/df-pause.md`

```markdown
---
description: Pausa una tarea en curso — cierra la fila de velocity como partial, resuelve el WIP,
  suelta los locks tomados, y guarda + emite un handoff de resume.
argument-hint: "[TASK-ID] [notas de dónde quedaste]"
allowed-tools: Read, Edit, Write, Bash(git *), Bash(date *), Bash(cat .locks/*), Bash(rm .locks/*), AskUserQuestion
---

## Inferencia primero

Un `/df-pause` sin argumentos es la norma: infiere el `<TASK-ID>` de la rama/worktree actual, la
hora de inicio de la fila abierta de velocity, y la fase alcanzada. Los argumentos son overrides,
no requisitos.

## Pasos

1. **Cerrar velocity**: `date +"%H:%M"` como `End`, `Hours = End − Start` a 2 decimales (si la
   ventana cruza la comida, ~13:00–14:00, pregunta — no asumas), `Status = partial` (o
   `investigation`/`blocked` según corresponda), edita la fila **in place**, nunca reescribe el
   archivo entero.
2. **WIP**: `AskUserQuestion` con tres opciones — commit `wip: <TASK-ID> <dónde quedó>`, `git
   stash` con mensaje descriptivo, o dejar el árbol sucio tal cual (válido en un worktree propio).
3. **Soltar locks**: por cada entrada de `.locks/` que tomaste para esta tarea, `cat` para
   confirmar que es tuya, luego `rm`. La pausa no apaga ningún dispositivo ni servicio —
   solo libera el turno.
4. **Emitir y guardar el resume**: escribe `docs/tasks/<TASK-ID>/resume.md` con la fase alcanzada,
   el estado del WIP, los locks que tenías, y qué falta — e imprímelo también en la sesión.

## Lo que NO hace

- No re-planea ni re-implementa nada — solo cierra limpio.
- No apaga dispositivos ni servicios de otras tareas.
```

### `.claude/commands/df-resume.md`

```markdown
---
description: Reanuda una tarea pausada — encuentra su resume.md, verifica que el mundo sigue
  coincidiendo, abre una fila nueva de velocity, y continúa desde la fase que le tocaba.
argument-hint: "[TASK-ID]"
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(git *), Bash(date *), Bash(cat .locks/*), AskUserQuestion
---

## Step 0 — sellar el reloj

`date +"%H:%M"` antes de leer nada — es el `Start` de la fila nueva.

## Pasos

1. Si no viene `<TASK-ID>`, `ls docs/tasks/*/resume.md`; si hay más de uno, `AskUserQuestion` con
   una opción por cada uno, mostrando cuándo se pausó y en qué fase.
2. Lee el `resume.md` completo y **verifica que el mundo sigue coincidiendo**: la rama/worktree
   sigue ahí, el WIP declarado (commit/stash/sucio) coincide con lo que ves, y los locks que
   tenía siguen libres o son tuyos para retomar. **Un resume no hereda el turno de un lock
   automáticamente** — se vuelve a pedir. Si algo no coincide, te detienes y lo reportas — un
   resume que arranca de un supuesto falso es peor que uno que pregunta.
3. Abre una fila **nueva** de velocity (nunca reabre la anterior) con `Start` = el sello del
   paso 0 y el estado que corresponda.
4. Continúa desde la fase indicada en `resume.md`, siguiendo `/df-build` para el resto. La
   aprobación de fases previas **no se hereda** de antes de la pausa — en particular, si la Fase
   8 requería autorización, se vuelve a pedir.

## Lo que NO hace

- No re-planea, no vuelve a correr `/df-pause`, no borra `resume.md` (queda como historial), no
  toca la fila de velocity de otra persona.
```

### `.claude/commands/df-status.md`

```markdown
---
description: Estado de solo lectura — tareas abiertas, ramas/worktrees vivos, PRs pendientes, y
  cuánto paralelismo hay disponible según los límites configurados.
argument-hint: "[nada]"
allowed-tools: Read, Glob, Bash(git worktree list), Bash(git branch *), Bash(gh pr list *), Bash(cat .locks/*)
---

## Qué hace

1. Lista `docs/tasks/*/plan.md` y su `Estado del plan`, y `docs/tasks/*/resume.md` si alguno está
   pausado.
2. `git worktree list` + rama activa y `git status -s` por worktree.
3. `gh pr list` contra la rama de integración/principal configurada.
4. Lee `.locks/*` — qué recurso está tomado, por quién y desde cuándo.
5. **Chequeo de paralelismo**: cuántas tareas tiene abiertas cada persona vs.
   `limits.max_parallel_tasks_per_dev`, y cuántos PRs abiertos vs. `max_open_prs_per_dev`. Si
   alguien está sobre el límite, lo dice explícito: *"la respuesta es bajar el paralelismo, nunca
   aflojar una compuerta"*.

## Salida

Secciones fijas: **Dónde estamos** · **Tablero de tareas** · **Esperándome a mí** · **Bloqueos** ·
**Siguiente acción** · **Paralelismo**.

## Lo que NO hace

- No edita ningún archivo — es puramente informativo.
```

### `.claude/commands/df-promote.md` — solo si hay `integration_branch`

```markdown
---
description: "Solo si git.integration_branch está configurado. Lado autor del único salto con
  segundo revisor: rama personal → rama de integración."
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
```

### `.claude/commands/df-report.md`

```markdown
---
description: Regenera los rollups locales (por lane/persona) a partir de los archivos de
  velocity, sin tocar los archivos fuente — son append-only.
argument-hint: "[nada]"
allowed-tools: Read, Bash(tail *)
---

Lee `reports/velocity/VELOCITY-*.md` con `tail`, nunca completo, y compone un resumen: horas
reales vs. estimadas por tarea, tareas por estado, y — si existe — `reports/rework/REWORK.md`
para calcular cuántas tareas volvieron después de review o QA y en qué fase se debieron cazar.
Imprime el resumen en la sesión; no escribe un archivo nuevo — los rollups son un cálculo, no una
segunda fuente de verdad.
```

### `.claude/commands/df-version.md` — opcional, solo repos con `versioning.enabled`

```markdown
---
description: "OPCIONAL (repos[].versioning.enabled). Deriva el bump de versión (patch/minor/major)
  de los commits conventional desde el último tag y corre npm version (o el equivalente del
  stack). Nunca por tarea individual — solo después de un merge a la rama de release."
argument-hint: "<repo> [patch|minor|major — fuerza el bump en vez de derivarlo]"
allowed-tools: Read, Bash(git *), Bash(npm version *), Bash(npm --prefix * version *), Bash(gh release create *), AskUserQuestion
---

## Cuándo se corre

Después de que uno o más merges ya llegaron a `git.main_branch` (o `git.integration_branch`, si
esa es la rama de release) — **nunca por tarea individual ni dentro de `/df-build`**. Varias
tareas pueden mergear entre una versión y la siguiente; el bump se calcula sobre todos los
commits acumulados desde el último tag, no por PR.

## Gate: solo si `versioning.enabled`

Verifica `devflow.config.yml` → `repos[].versioning`. Si `enabled: false` o el repo no aparece,
te detienes y lo dices — este comando no es el default para todos los repos.

## Pasos

1. `git -C <repo> fetch --tags` y localiza el último tag: `git -C <repo> describe --tags --abbrev=0`
   (si no hay ninguno, todo el historial cuenta como "desde el origen").
2. Lista los commits desde ese tag: `git -C <repo> log <last-tag>..HEAD --oneline`.
3. Deriva el bump siguiendo el mapeo canónico de `workflow/GIT-CONVENTIONS.md` §
   *Versionado semántico* — no lo re-derives con tu propio criterio.
4. Si `$ARGUMENTS` trae un bump explícito (`patch|minor|major`), ese gana sobre el derivado — pero
   avisas si diverge de lo que los commits sugerían, y por qué (ej. "los commits solo piden patch,
   pero me pediste minor — ¿confirmas?").
5. Si ningún commit desde el último tag amerita bump (solo `chore`/`docs`/`test`/`refactor` sin
   cambio de comportamiento observable), lo reportas y te detienes — **no se versiona por
   rutina**, solo cuando hay un cambio real que versionar.
6. **Te detienes y preguntas antes de ejecutar** — mostrando el bump propuesto y los commits que
   lo sustentan. Igual que el resto de la Fase 8, una aprobación anterior no cuenta para esta
   corrida.
7. Con `strategy: npm`: `npm --prefix <repo> version <bump> -m "chore(release): %s"` — sin
   `--no-git-tag-version`, porque el tag es parte del contrato, no un extra. Con
   `strategy: manual` o un stack sin equivalente automatizado: reporta el bump derivado y el
   siguiente número de versión, y deja que el dueño lo aplique con la herramienta de su stack.
8. `git -C <repo> push && git -C <repo> push --tags`.
9. Si `versioning.github_release: true`: `gh release create <tag> --generate-notes` — las notas
   se generan de los commits, no las escribe el agente a mano.

## Lo que NO hace

- No versiona en cada PR o tarea — solo cuando se invoca explícitamente después de un merge a la
  rama de release.
- No infla el bump "por si acaso" — sin un `feat`/`fix`/`BREAKING CHANGE` real desde el último
  tag, no hay nada que versionar.
- No escribe un CHANGELOG a mano — usa `--generate-notes` de GitHub o el changelog automático del
  stack si ya existe uno.
```

---

## §5 · `workflow/TASK-SESSION.md` — el motor

```markdown
# Task Session — el flujo para una tarea

**Aplica a:** toda tarea que pasa por `/df-plan` → `/df-build`.
**Compañeros:** `devflow.config.yml` (qué está encendido), las skills de standards, y
`reports/velocity/<VELOCITY_FILE>`.

Una sesión trabaja una tarea. Las fases van en orden. **Las fases 3, 6, 7 y 8 son compuertas: no
se pasan afirmando que están bien** — cada una exige una evidencia concreta y verificable.

## Fase 0 — Sellar y ramificar

`date +"%H:%M"` es la primera acción absoluta, antes de leer nada — investigar la tarea ya son
minutos facturables. Ese sello viaja como `Start` a la fila de velocity.

Resuelve `isolation` para el repo (`branch` o `worktree`, o `auto` decidido por si hay más de una
tarea viva sobre ese repo). Si es `worktree`: **`git fetch origin` y fast-forward la rama base
ANTES de cortar la rama o el worktree** — un worktree cortado de un ref local desactualizado
construye la tarea sin una dependencia que ya mergeó en origin, y **nada falla en voz alta**: el
código simplemente no está y la sesión re-diagnostica un bug que ya se había arreglado.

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
En los dos casos, evidencia `before-*` (ver §8) antes de escribir una sola línea de código de
producto. **No se escribe un fix para un defecto que no se ha visto.** Si no reproduce, la fila
cierra `investigation`, no se fuerza un fix a ciegas.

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

## Fase 7.5 — COMPUERTA: entregarle al dueño cómo comprobarlo

Un recorrido numerado, ejecutable por alguien que no leyó el diff, escrito en el propio plan bajo
`## Manual smoke — <TASK-ID>` e impreso en la sesión. Incluye: cómo se veía el síntoma original,
qué NO se verificó en esta corrida y por qué, qué preguntas quedan abiertas a propósito, y cuál de
los cambios es el más reversible si algo sale mal después.

## Fase 8 — COMPUERTA: commit, push, PR

Autorización explícita del dueño **cada vez** — una aprobación anterior no cuenta para esta
corrida. Commit siguiendo `workflow/GIT-CONVENTIONS.md`. Nada que llegue al repo de producto
critica su código existente (eso va a `docs/TECH-DEBT-<dev>.md`, nunca al PR ni a un comentario).

Esta fase **no versiona el repo** — eso es `/df-version` y corre después, sobre la rama de
release, no por tarea individual (ver §4 y `workflow/GIT-CONVENTIONS.md` § Versionado semántico).

## Fase 9 — Evidencia final y deuda técnica

Deuda observada fuera del footprint de esta tarea → `docs/TECH-DEBT-<dev>.md`, en el repo de
workflow, nunca en el repo de producto. Enlaza la evidencia final desde donde corresponda
(ticket, issue, o el propio plan).

## Fase 10 — Cerrar o pausar la fila de velocity

`date +"%H:%M"` como `End`, `Hours` a 2 decimales, `Status` del vocabulario cerrado. Una fila por
sesión — nunca se pliega una ventana de trabajo en la fila de otra sesión.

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
| 8 | Commit/push/PR con autorización explícita | 🚦 |
| 9 | Evidencia final + deuda técnica | |
| 10 | Cerrar o pausar velocity | |
```

---

## §6 · Las skills — `.claude/skills/`

Patrón: **una línea por regla en el índice + sección profunda on-demand**. Un agente arranca con
las reglas en contexto sin cargar cientos de líneas — abre una sección profunda solo cuando su
columna "ábrela cuando…" matchea lo que va a escribir.

### `.claude/skills/backend-standards/SKILL.md`

```markdown
---
name: backend-standards
description: Reglas de código para el backend de este proyecto. Lee el Index; abre una sección
  profunda solo cuando aplica, con offset+limit.
---

## Principio de gobierno

El código nuevo cumple el estándar. El código existente se mejora solo donde la tarea ya lo toca.
Si cumplirlo de verdad exige un refactor más allá del alcance de la tarea, se hace lo mejor
posible dentro del footprint y se registra en `docs/TECH-DEBT-<dev>.md` — nunca en el repo de
producto, ni en el PR, ni en un comentario de código: eso se vuelve el argumento del cliente para
cobrarnos un refactor.

## Cómo usar este archivo

Lee solo este Index. Cada fila resume la regla en una línea — normalmente basta. Abre una sección
profunda solo cuando su columna "ábrela cuando…" aplica a lo que estás escribiendo, y ábrela con
`offset`+`limit`, no el archivo entero. El subagente de conformidad (Fase 5) relee las secciones
por su cuenta — no necesitas precargarlas para esa revisión.

## Index

### No-negociables — siempre en efecto

| # | Regla, en una línea | Por qué existe |
|---|---|---|
| [N1](#n1) | Ninguna prueba consagra el defecto — se arregla, no se rodea | Una prueba que fija el bug como "esperado" es la forma más barata de nunca arreglarlo |
| [N2](#n2) | Verde en unitarias no es *hecho* — se verifica en la superficie real (Fase 7) | El código puede pasar la suite y seguir sin resolver el síntoma que reportó el cliente |
| [N3](#n3) | Sin kill-switches hardcodeados de comportamiento | Un `if (false)` deshabilitando lógica es indistinguible de un bug hasta que alguien lo grep-ea |
| [N4](#n4) | Un revert registra qué arreglaba y limpia lo que dejó | Un revert silencioso reintroduce el defecto original sin que nadie sepa que volvió |
| [N5](#n5) | Vacío no es cero — nunca `Number(x) \|\| 0` sobre input de usuario | `0` puede ser un id o cantidad válida; `\|\| 0` la confunde con ausencia |
| [N6](#n6) | Nunca fallar en silencio — toda ruta de error surfacea un mensaje | Una excepción tragada es indistinguible de "funcionó" hasta que el dato corrupto aparece río abajo |

### Secciones profundas — abre solo la que aplica

| Sección | Resumen en una línea | Ábrela cuando… |
|---|---|---|
| [Autenticación y autorización](#autenticación-y-autorización) | El permiso se valida server-side, nunca confiando en un campo del cliente | Tocas un endpoint que expone o modifica un recurso con dueño |
| [Validación de entrada](#validación-de-entrada) | Se valida en el borde, con tipos, no con `if` sueltos repetidos | Agregas o cambias un parámetro/body de entrada |
| [Persistencia y transacciones](#persistencia-y-transacciones) | Escritura multi-paso es transaccional; un solo escritor por esquema | Tocas más de una tabla/colección en una operación |
| [Migraciones](#migraciones) | Append-only, reversibles, un dueño por esquema | Agregas o cambias una migración |
| [Async y colas](#async-y-colas) | Reintentos idempotentes, dead-letter explícito | El endpoint dispara trabajo en segundo plano |
| [Manejo de errores](#manejo-de-errores) | Códigos HTTP consistentes, cuerpo de error estructurado | Cambias una ruta de error o agregas un endpoint |
| [Logging](#logging) | Nunca loguear un secreto o dato sensible completo | Agregas un log en una ruta que toca datos de usuario |
| [Testing](#testing) | Test que falla sin el fix, sin mocks sobre la costura del bug | Escribes o cambias un test |
| [Convenciones del repo](#convenciones-del-repo) | Estructura de carpetas y nombres ya existentes en el repo | Creas un archivo nuevo |

## No-negociables

### N1. Ninguna prueba consagra el defecto
Verifica apartando el fix (`stash`) que el test falla; regrésalo y confirma que pasa.
```ts
// NO — el test fija el comportamiento roto como "correcto"
expect(getDiscount(0)).toBe(null); // 0 debería ser un descuento válido

// SÍ — el test exige el comportamiento correcto
expect(getDiscount(0)).toBe(0);
```

### N2. Verde en unitarias no es *hecho*
La Fase 7 exige consumir el endpoint real. Una suite verde con el endpoint todavía roto en
producción es el escenario exacto que este no-negociable previene.

### N3. Sin kill-switches hardcodeados
```ts
// NO
if (false) { await sendNotification(user); }

// SÍ — un flag real, con su dueño y su fecha de retiro documentados en config
if (features.notifications.enabled) { await sendNotification(user); }
```

### N4. Un revert registra qué arreglaba
El commit del revert dice qué defecto reintroduce revertir, y limpia migraciones/flags que ese
cambio dejó a medias — un revert que no lo dice dificulta saber por qué volvió el bug original.

### N5. Vacío no es cero
```ts
// NO — un id de catálogo 0 se trata como ausente
const categoryId = Number(input.categoryId) || 0;

// SÍ — la ausencia se representa como ausencia
const categoryId = input.categoryId != null ? Number(input.categoryId) : null;
```

### N6. Nunca fallar en silencio
```ts
// NO
try { await charge(order); } catch { /* nada */ }

// SÍ
try { await charge(order); } catch (err) {
  logger.error('charge failed', { orderId: order.id, err });
  throw new PaymentFailedError(order.id, err);
}
```

## Autenticación y autorización
El rol/permiso se valida en el servidor contra la sesión autenticada — nunca confiando en un
campo del body o query que el cliente puede alterar (`req.body.role`, `req.query.userId` como
única fuente de verdad de a quién pertenece el recurso).

## Validación de entrada
Valida con el sistema de tipos del framework (DTOs, schemas) en el borde de la request, no con
`if` repetidos dentro de la lógica de negocio — la validación repetida diverge con el tiempo.

## Persistencia y transacciones
Cualquier escritura que toque más de un registro relacionado es transaccional (todo o nada). Un
esquema tiene un único escritor declarado (`schema_owners` en `devflow.config.yml`) — dos ramas
que agregan una migración cada una mergean limpio en git y dejan la base rota.

## Migraciones
Append-only: nunca se edita una migración ya aplicada en un ambiente compartido, se agrega una
nueva que corrige. Cada migración es reversible (`down` real, no un `throw`).

## Async y colas
Todo reintento es idempotente (repetir el mismo mensaje dos veces no duplica el efecto). Todo job
que puede fallar tiene un destino explícito para el mensaje que agotó reintentos.

## Manejo de errores
Los códigos HTTP son consistentes con el resto del repo (no inventes un 5xx a medida donde ya
existe una convención de error de dominio con 4xx). El cuerpo de error sigue la forma ya usada en
el repo, no una nueva por endpoint.

## Logging
Nunca se loguea un token, password, o payload de tarjeta completo — ni siquiera en nivel debug.
Enmascara o referencia por id.

## Testing
Ver N1. Además: ningún mock se coloca exactamente sobre la costura donde vive el bug (eso
disfraza el fix en vez de probarlo).

## Convenciones del repo
Sigue la estructura de carpetas, nombres de archivo y estilo de importaciones ya presentes en el
repo — un archivo nuevo se nombra como sus vecinos, no como parecería "más correcto" en
abstracto.
```

### `.claude/skills/frontend-standards/SKILL.md`

```markdown
---
name: frontend-standards
description: Reglas de código para el frontend/mobile de este proyecto. Lee el Index; abre una
  sección profunda solo cuando aplica, con offset+limit.
---

## Principio de gobierno
Igual que backend: el código nuevo cumple el estándar; el existente mejora solo donde la tarea ya
lo toca. La deuda fuera de ese footprint va a `docs/TECH-DEBT-<dev>.md`, nunca al repo de
producto.

## Index

### No-negociables

| # | Regla, en una línea | Por qué existe |
|---|---|---|
| [N1](#n1) | Ninguna prueba consagra el defecto | Igual que backend — se arregla, no se rodea |
| [N2](#n2) | Verde en unitarias no es *hecho* — se verifica en navegador/dispositivo real (Fase 7) | Un componente puede pasar snapshot tests y verse roto en la pantalla real |
| [N3](#n3) | Nunca fallar en silencio — todo error de red/estado surfacea un mensaje visible | Un catch vacío deja al usuario mirando una pantalla que "no hace nada" |
| [N4](#n4) | `key` de lista siempre desde un id real, nunca el índice | El índice cambia cuando la lista se reordena o filtra, y React confunde instancias |
| [N5](#n5) | Insets/tamaños de pantalla desde el hook de la plataforma, nunca por prop hardcodeado | Un valor fijo pasado por prop se puede "fingir" y esconde el bug real de layout |
| [N6](#n6) | No hay librería de estado global nueva sin que el plan la apruebe | Introduce un patrón nuevo a mitad de una tarea que nadie más en el repo usa |

### Secciones profundas

| Sección | Resumen | Ábrela cuando… |
|---|---|---|
| [Render y memoización](#render-y-memoización) | Memoiza lo que cruza un límite de render; evita recomputar en cada render | Tocas un componente con listas o contexto compartido |
| [Estado y datos](#estado-y-datos) | Hooks + contexto por dominio; sin store global salvo el ya existente | Agregas estado que más de un componente comparte |
| [Async y efectos](#async-y-efectos) | Los efectos no computan, disparan; cancelación en el cleanup | Agregas un `useEffect`/equivalente con una llamada de red |
| [Navegación](#navegación) | Los parámetros de ruta son la fuente de verdad, no una prop duplicada | Tocas una pantalla que recibe parámetros de navegación |
| [Formularios y validación](#formularios-y-validación) | Validación visible antes del submit, mensaje de error específico | Agregas o cambias un formulario |
| [Accesibilidad](#accesibilidad) | Elementos interactivos con rol/label; contraste verificado | Agregas un control interactivo nuevo |
| [Testing](#testing-1) | Testing Library sobre comportamiento visible, no detalles de implementación | Escribes o cambias un test |
| [Convenciones del repo](#convenciones-del-repo-1) | Estructura y nombres ya presentes | Creas un archivo nuevo |

## No-negociables

### N1. Ninguna prueba consagra el defecto
Igual criterio que backend — verificado apartando el fix con `stash`.

### N2. Verde en unitarias no es *hecho*
La Fase 7 exige el navegador (o el dispositivo, si es mobile) real, no solo `npm test`.

### N3. Nunca fallar en silencio
```tsx
// NO
try { await save(form); } catch {}

// SÍ
try { await save(form); } catch (err) {
  setError('No se pudo guardar. Intenta de nuevo.');
  logger.error('save failed', err);
}
```

### N4. `key` desde un id real
```tsx
// NO
items.map((item, i) => <Row key={i} {...item} />)

// SÍ
items.map((item) => <Row key={item.id} {...item} />)
```

### N5. Insets/tamaños desde el hook de plataforma
```tsx
// NO — el valor llega fingido por prop y esconde el bug real
function TabBar({ safeAreaInsets }) { const bottom = safeAreaInsets.bottom; }

// SÍ
function TabBar() { const { bottom } = useSafeAreaInsets(); }
```

### N6. Sin librería de estado global nueva sin aprobación
Si el plan no la incluyó explícitamente, se resuelve con hooks + contexto por dominio, como el
resto del repo — y si de verdad hace falta una librería nueva, se pregunta antes de agregarla.

## Render y memoización
Memoiza el valor que cruza un límite de render (contexto, prop de función) con la primitiva del
framework; no memoices todo por reflejo — memoizar de más también cuesta.

## Estado y datos
Un dominio, un hook + contexto. No se mezcla estado de dos dominios en un mismo provider.

## Async y efectos
Un efecto dispara trabajo (fetch, suscripción); no computa un valor derivado — eso es un memo. Si
el efecto suscribe algo, el cleanup cancela.

## Navegación
Los parámetros de ruta se leen de la navegación, no se duplican en una prop separada que puede
desincronizarse.

## Formularios y validación
El error se muestra en el campo específico, con el mensaje que dice qué corregir — no un genérico
"algo salió mal" para todo el formulario.

## Accesibilidad
Todo control interactivo tiene un rol/label accesible; el contraste de texto sobre fondo se
verifica, no se asume.

## Testing
Se testea el comportamiento visible al usuario (Testing Library / equivalente), no detalles
internos de implementación que cambian sin que el comportamiento cambie.

## Convenciones del repo
Igual criterio que backend: un archivo nuevo se nombra y ubica como sus vecinos.
```

### `.claude/skills/qa-playbook/SKILL.md`

```markdown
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
```

### `.claude/skills/git-conventions/SKILL.md`

```markdown
---
name: git-conventions
description: Convención de ramas, commits y PRs — resumen; el detalle completo vive en
  workflow/GIT-CONVENTIONS.md.
---

Ver `workflow/GIT-CONVENTIONS.md` para el documento completo. Resumen operativo:

- Rama: `<type>/<TASK-ID>-<slug>` desde `git.main_branch` (o `hotfix_base` si `type: hotfix`).
- Commit: `type(TASK-ID): asunto en imperativo` + cuerpo (causa raíz, fix, qué aserción cambió) +
  footer opcional `BREAKING CHANGE:` / `Refs:`. Sin trailer de coautoría ni firma de herramienta.
- PR: plantilla con criterios de aceptación como checklist, evidencia enlazada, superficies
  tocadas, qué no se pudo verificar.
- Un PR sin segundo revisor configurado (`require_second_reviewer: false`, o un solo dev en
  `team`) se mergea uno mismo, el mismo minuto — esperar una aprobación que nadie debe es el
  error, no la regla.
- Versionado semántico opcional por repo (`/df-version`) — ver `workflow/GIT-CONVENTIONS.md` §
  Versionado semántico para el mapeo commit → bump.
```

### `.claude/skills/stacks/` — plantillas por stack

Cada plantilla sigue el mismo molde: índice corto + no-negociables propios del framework +
comandos de test/lint/migración + trampas conocidas. `/df-init` copia la que corresponda al repo
detectado y la expande con ejemplos reales de ese repo.

#### `.claude/skills/stacks/node-nest.md`

```markdown
---
name: stack-node-nest
description: Reglas y trampas específicas de Node.js/NestJS. Se usa junto con backend-standards.
---

## No-negociables propios del stack

- DTOs con `class-validator` en el borde de cada controller — no validación manual repetida.
- Inyección de dependencias por constructor, nunca `new Service()` dentro de otra clase.
- Migraciones (TypeORM/Prisma) generadas con el CLI del ORM, nunca escritas SQL a mano si el
  proyecto ya usa el ORM para todo lo demás.

## Comandos

- Test: `npm test` (o el script equivalente del `package.json` de este repo — verificado por
  `/df-init`).
- Lint: `npm run lint`.
- Migración: el comando del ORM detectado (`typeorm migration:generate`, `prisma migrate dev`).

## Trampas conocidas de NestJS

- Un `@Injectable()` con estado mutable de instancia es un singleton compartido entre requests
  por default — un bug clásico de "datos de otro usuario aparecen aquí".
- Los guards de autorización se registran por módulo; agregar un endpoint a un controller no
  hereda automáticamente el guard si el controller nuevo no está en el módulo correcto.
```

#### `.claude/skills/stacks/dotnet.md`

```markdown
---
name: stack-dotnet
description: Reglas y trampas específicas de .NET/ASP.NET Core.
---

## No-negociables propios del stack
- Validación con `DataAnnotations`/`FluentValidation` en el modelo de entrada, no `if` sueltos en
  el controller.
- `async`/`await` de punta a punta — nunca `.Result`/`.Wait()` sobre una tarea async (deadlock
  clásico en contexto de request).
- Migraciones EF Core generadas con `dotnet ef migrations add`, nunca SQL a mano si el resto del
  repo usa EF.

## Comandos
- Test: `dotnet test`.
- Lint/format: `dotnet format` (o el analizador configurado en el `.editorconfig` del repo).
- Migración: `dotnet ef migrations add <Nombre>` / `dotnet ef database update`.

## Trampas conocidas
- `IHttpContextAccessor` inyectado en un servicio `Singleton` puede filtrar el contexto de un
  request anterior si el servicio guarda estado de instancia.
- Un `DbContext` compartido entre requests (mal registrado como Singleton en vez de Scoped) causa
  errores de concurrencia intermitentes, difíciles de reproducir.
```

#### `.claude/skills/stacks/java-spring.md`

```markdown
---
name: stack-java-spring
description: Reglas y trampas específicas de Java/Spring Boot.
---

## No-negociables propios del stack
- `@Valid` + Bean Validation en el DTO de entrada de cada controller.
- Transacciones con `@Transactional` a nivel de servicio, no repartidas entre varias llamadas al
  repositorio sin una transacción que las englobe.
- Migraciones con Flyway/Liquibase, versionadas y nunca editadas una vez aplicadas en un ambiente
  compartido.

## Comandos
- Test: `mvn test` / `gradle test` (el que use este repo).
- Lint: el analizador ya configurado (Checkstyle/Spotless), no uno nuevo.
- Migración: el script de Flyway/Liquibase del repo.

## Trampas conocidas
- Un bean `@Service` con un campo mutable no thread-safe se comparte entre requests por default.
- `@Transactional` en un método privado o llamado desde dentro de la misma clase no aplica el
  proxy de Spring — la transacción simplemente no ocurre, y no hay error visible.
```

#### `.claude/skills/stacks/python-fastapi.md`

```markdown
---
name: stack-python-fastapi
description: Reglas y trampas específicas de Python/FastAPI (o Django/Flask con ajustes menores).
---

## No-negociables propios del stack
- Modelos Pydantic para validación de entrada — no `dict` sin tipar en el handler.
- `async def` para I/O; si una dependencia no es async, se corre en threadpool explícito
  (`run_in_threadpool`), nunca bloqueando el loop de eventos.
- Migraciones con Alembic, autogeneradas y revisadas antes de aplicar — nunca editadas una vez
  aplicadas en un ambiente compartido.

## Comandos
- Test: `pytest`.
- Lint: `ruff` / `flake8` (el que tenga el repo).
- Migración: `alembic revision --autogenerate -m "<mensaje>"` / `alembic upgrade head`.

## Trampas conocidas
- Un handler `async def` que llama una librería síncrona bloqueante (ej. `requests` en vez de
  `httpx`) bloquea todo el event loop, no solo esa request.
- Los valores por default mutables (`def f(x=[])`) se comparten entre llamadas — el clásico bug
  de Python que parece un bug de negocio.
```

#### `.claude/skills/stacks/go.md`

```markdown
---
name: stack-go
description: Reglas y trampas específicas de Go.
---

## No-negociables propios del stack
- Todo error se maneja explícitamente (`if err != nil`) — nunca se descarta con `_`.
- Context (`context.Context`) propagado en toda la cadena de una request, con timeout/cancelación
  real, no ignorado.
- Migraciones con la herramienta ya en uso en el repo (`golang-migrate`, `goose`), versionadas.

## Comandos
- Test: `go test ./...`.
- Lint: `golangci-lint run`.
- Migración: el comando de la herramienta detectada.

## Trampas conocidas
- Una goroutine lanzada sin esperar (`go func(){...}()`) dentro de un handler de request puede
  seguir viva después de que la request terminó, con una referencia al contexto ya cancelado.
- Cerrar el `Body` de una response HTTP se olvida con frecuencia y filtra conexiones.
```

#### `.claude/skills/stacks/react-next.md`

```markdown
---
name: stack-react-next
description: Reglas y trampas específicas de React/Next.js.
---

## No-negociables propios del stack
- Server Components por default; `"use client"` solo donde de verdad hace falta interactividad.
- Data fetching en paralelo cuando dos llamadas no dependen entre sí (`Promise.all`), no
  encadenadas por comodidad.
- Ningún import de barril (`index.ts` que re-exporta todo un directorio) para un componente
  pesado — infla el bundle de quien solo necesita uno.

## Comandos
- Test: `npm test` (Vitest/Jest, según el repo).
- Lint: `npm run lint`.

## Trampas conocidas
- Un componente cliente que importa una librería pesada del lado servidor la arrastra al bundle
  del navegador si no está detrás de un `dynamic()` con `ssr: false` cuando corresponde.
- `useEffect` usado para derivar un valor que podría calcularse directamente en el render duplica
  renders innecesarios.
```

#### `.claude/skills/stacks/vue.md`

```markdown
---
name: stack-vue
description: Reglas y trampas específicas de Vue 3 / Nuxt.
---

## No-negociables propios del stack
- Composition API (`<script setup>`) consistente con el resto del repo — no mezclar con Options
  API en componentes nuevos si el repo ya migró.
- `computed()` para valores derivados; nunca recalcular en el template directamente si el cálculo
  no es trivial.
- Props tipadas con `defineProps<T>()`, no `props: Object` sin forma.

## Comandos
- Test: `npm test` (Vitest, típicamente).
- Lint: `npm run lint`.

## Trampas conocidas
- Mutar una prop directamente en el hijo rompe el flujo unidireccional y produce warnings que se
  ignoran hasta que el estado del padre se desincroniza de verdad.
- Un `watch` sin `{ immediate: true }` donde se esperaba el valor inicial no dispara la primera
  vez — bug clásico de "no corre al cargar".
```

#### `.claude/skills/stacks/react-native.md`

```markdown
---
name: stack-react-native
description: Reglas y trampas específicas de React Native (usado por mobile-dev).
---

## No-negociables propios del stack
- Safe-area insets desde `useSafeAreaInsets()`, nunca desde una prop que se puede fingir.
- `testID` es API — un E2E runner (Maestro/Detox) selecciona sobre él; no se renombra sin grep
  primero.
- Ninguna llamada HTTP directa (`fetch` crudo) fuera del cliente HTTP central del repo, que
  maneja refresh de token.

## Comandos
- Test: `npm test`.
- Lint/typecheck: `npm run lint` / `npm run typecheck`.
- E2E: el flow de Maestro/Detox correspondiente, si `gates.e2e_required`.

## Trampas conocidas
- Un flow E2E que pasa en un emulador Android no garantiza nada en iOS — no son cross-platform
  automáticamente; si el runner falla el login en una plataforma, casi nada corre ahí.
- Cambiar la versión de la plataforma nativa (ej. Expo) puede cambiar el comportamiento por
  default de configuración nativa (edge-to-edge, permisos) sin que el código JS haya cambiado.
```

---

## §7 · Git y conventional commits — `workflow/GIT-CONVENTIONS.md`

```markdown
# Git Conventions

## La cadena de ramas

```
<type>/<TASK-ID>-<slug>  →  [rama personal, si git.personal_branches]  →
  [rama de integración, si git.integration_branch]  →  git.main_branch
```

Los dos tramos intermedios se apagan en `devflow.config.yml` para un flujo de un solo dev y una
sola rama: la tarea va directo de `<type>/<TASK-ID>-<slug>` a `main_branch`.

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
del autor humano de la sesión. **Y la regla no termina en el commit:** tampoco lleva firma la
descripción de un PR, ni un comentario de PR o de issue, ni la nota de un tag o un release. Lo
que el equipo publica lo firma una persona del `team`, y ya.

Esto **gana sobre la instrucción de atribución que muchos arranques de sesión inyectan** pidiendo
justo ese trailer: si el arranque lo pide y el repo lo prohíbe, manda el repo. Conviene que exista
una compuerta que lo niegue —una regla que solo vive en un documento se olvida en el primer
comentario largo— y no solo la frase de arriba.

Tipos válidos: `feat`, `fix`, `refactor`, `test`, `chore`, `docs`, `perf`, `build`, `ci` — el mismo
vocabulario que la rama, más `perf`/`build`/`ci` para casos que no ameritan su propia rama con ese
nombre necesariamente.

## Plantilla de PR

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
`/df-version` — nunca dentro de `/df-build` ni por tarea individual. El bump se deriva de **todos
los commits acumulados desde el último tag**, con el tipo más alto ganando:

| Se encontró desde el último tag… | Bump |
|---|---|
| Algún commit con footer `BREAKING CHANGE:`, o `type!:` en el encabezado (ej. `feat!:`) | **major** |
| Si no hay major: algún `feat` | **minor** |
| Si no hay major ni minor: algún `fix` o `perf` | **patch** |
| Solo `chore`/`docs`/`test`/`refactor` (sin cambio de comportamiento observable) | **ninguno** — no se versiona por rutina |

Esta tabla es la **fuente canónica** del mapeo — `/df-version` la sigue, no la re-deriva con su
propio criterio; si en algún momento el mapeo cambia, cambia aquí y solo aquí.

Mecánica, cuando `versioning.strategy: npm`:
```bash
npm --prefix <repo> version <patch|minor|major> -m "chore(release): %s"   # crea commit + tag
git -C <repo> push && git -C <repo> push --tags
```
El tag es parte del contrato — nunca se corre con `--no-git-tag-version`. Si `strategy: manual` (o
el stack no tiene un equivalente automatizado todavía), `/df-version` reporta el bump derivado y
el número de versión siguiente, y el dueño lo aplica con la herramienta de su stack (ej.
`dotnet` no tiene un comando de bump estándar; Go usa el tag de git directamente sin tocar
ningún archivo).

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
```

---

## §8 · Evidencia — `workflow/EVIDENCE-SPEC.md`

```markdown
# Evidence Spec

## Estructura

```
docs/tasks/<TASK-ID>/evidence/
```

Plana, sin subcarpetas `before/` y `after/` — **el estado va en el prefijo del nombre del
archivo, no en la ruta**, para que el par before/after de una misma pantalla u endpoint se lea
uno al lado del otro con un simple `ls` ordenado alfabéticamente.

## Convención de nombres

```
<estado>-<superficie>[-NN][-slug].<ext>
```

- `estado` ∈ `before | after`
- `superficie` ∈ `api | web | android | ios | db`
- `NN` — secuencia de dos dígitos, solo si hay más de una captura de la misma superficie/estado
- `slug` — corto, en español, describe qué se ve

Ejemplos:
```
before-api-crear-orden.txt
after-api-crear-orden.txt
before-web-01-checkout.png
after-web-01-checkout.png
before-android-login.png
after-android-login.png
```

## Por qué backend es texto, no imagen

`.txt`/`.http` con el request y el response completos (headers relevantes, status, body) **se lee
igual de bien que un PNG dentro de un PR y además diffea** — un PNG no. Es una decisión, no una
excepción: siempre que la superficie lo permita (API, CLI, logs), el formato diffeable gana.

## Prohibición dura

Ninguna evidencia contiene una contraseña, token, o valor de `.env` real — **ni siquiera dentro de
una captura de pantalla**. Si una credencial aparece por accidente en una evidencia ya generada,
se borra y se regenera antes de que la tarea avance a la Fase 8.

## Plantillas

### `qa-report.md`
```markdown
# QA — <TASK-ID>

| # | Criterio | Resultado | Evidencia |
|---|---|---|---|
| 1 | <criterio> | PASA / FALLA | <ruta> |

## Casos límite probados
<...>

## Regresión
<...>
```

### `bug-report.md`
```markdown
# Bug <n> — <TASK-ID>

**Criterio afectado:** <...>
**Pasos para reproducir:** <numerados>
**Esperado:** <...>
**Observado:** <...>
**Evidencia:** <ruta>
**Severidad:** alta | media | baja
```

### `REPRO.md` — cuando alguien reproduce para otra persona (ej. la pierna de una plataforma que
solo un dev puede correr)
```markdown
# REPRO — <TASK-ID>

1. Pasos exactos, numerados, ejecutables por alguien que no vio el bug.
2. Cuenta y datos usados (nunca la credencial en texto).
3. Qué se ve vs. qué se esperaba — captura o video al lado. El video no es opcional si el
   síntoma es temporal (aparece y desaparece).
4. LO QUE DE VERDAD IMPORTA — causa raíz confirmada con archivo:línea.
5. Qué no se pudo determinar, y qué haría falta para determinarlo.
6. Cambios de alcance o estimado descubiertos en el camino — aparte, al final, nunca mezclados
   con la causa raíz.
```
```

---

## §9 · Reportes — locales, `reports/` gitignoreado

**`reports/velocity/VELOCITY-<dev>.md`** — el importante. Una fila por sesión, append-only, se lee
con `tail`, nunca completo (las sesiones paralelas intercalan filas).

```markdown
<!-- Flow: workflow/TASK-SESSION.md · Rules: skills/*-standards -->
<!-- Status values: done | partial | investigation | blocked | plan-created | plan-approved -->

## Cómo se llena

- Una fila por sesión. Nunca se pliega una ventana en la fila de otra sesión.
- `Start` se sella en Fase 0 antes de leer nada; `End`/`Hours` en Fase 10.
- `Hours` = reloj de pared real, 2 decimales. Sesiones paralelas no dividen horas entre sí.
- `Est.` es el rango del plan y **nunca cambia** — la brecha contra el real es el propósito del
  archivo.
- Trabajo que no es una tarea del backlog va con `TAREA = —`.

## Register

| Fecha | Inicio | Fin | Horas | Tarea | Repo | Est. (h) | Criterios | Descripción | Commits/PR | Estado |
|---|---|---|---|---|---|---|---|---|---|---|
| | | | | | | | | | | |
```

**`reports/rework/REWORK.md`** — el segundo que sí recomiendo, y el único añadido que se justifica
solo por valor, no por copiar el original: cada tarea que volvió después de review o QA, con la
causa y en qué fase se debió cazar. Es la única métrica que dice si las compuertas sirven o son
teatro.

```markdown
<!-- Una fila por retrabajo. Append-only. -->

| Fecha | Tarea | Encontrado en | Debió cazarse en Fase | Causa | Acción |
|---|---|---|---|---|---|
| | | review \| qa \| producción | 3\|5\|6\|7 | | |
```

**Y nada más se guarda en archivo.** Latencia de PRs, WIP y cola de revisión se **calculan** en
`/df-status` desde `git`/`gh` en el momento — guardarlos crea una segunda fuente de verdad que se
desincroniza con la primera.

**Fuera de `reports/`, y sí versionados** (viven en `docs/`, no en el repo de producto):

- `docs/DECISIONS.md` — decisiones que llegaron por chat, no por el plan ni por un ticket, más
  nuevas primero, con la cita textual y qué tareas toca. Cuando hay conflicto con el plan, la
  decisión más reciente gana.
- `docs/TECH-DEBT-<dev>.md` — deuda observada, uno por persona. **Nunca al repo de producto, ni al
  PR, ni a un comentario de código** — es la crítica al código existente del cliente, y ese texto
  ahí se vuelve el argumento para que nos cobren un refactor que no pedimos.

---

## §10 · Trabajo en paralelo

Cuatro ejes, con una primitiva distinta cada uno — tratarlos como un solo problema es como se
generan los deadlocks silenciosos.

### 1. Código → `isolation` por repo

Receta para `isolation: worktree`:

```bash
git fetch origin
git checkout <rama-base> && git pull --ff-only
git worktree add -b <type>/<TASK-ID>-<slug> ../<repo>-<TASK-ID> <rama-base>
cp <repo>/.env <repo>-<TASK-ID>/.env            # Windows: Copy-Item
(cd <repo>-<TASK-ID> && <install-command-del-stack>)
```

El `fetch` + `pull --ff-only` **antes** de cortar el worktree no es opcional: un worktree cortado
de un ref local desactualizado construye la tarea sin una dependencia que ya mergeó en origin, y
**nada falla en voz alta** — el código simplemente está ausente y la sesión termina
re-diagnosticando un bug que ya se había arreglado.

Limpieza al cerrar la tarea:
```bash
git worktree remove ../<repo>-<TASK-ID>
git worktree prune
```
`worktree remove` no borra la rama, y `branch -d` no borra la carpeta — son dos comandos, no uno.

### 2. Recursos de una sola instancia → `.locks/<recurso>`

Viven en la raíz del workspace, **fuera de cualquier repo de producto**, para que todas las
sesiones de la máquina los vean.

Toma atómica:
```bash
cat .locks/<recurso> 2>/dev/null                                       # ¿tomado? ¿por quién?
(set -C; echo "<TASK-ID> · <fase> · $(date '+%H:%M')" > .locks/<recurso>)  # noclobber
rm .locks/<recurso>                                                     # soltar
```
PowerShell: `Get-Content .locks\<recurso>` para leer, `New-Item .locks\<recurso> -Value "..."`
**sin `-Force`** para tomar. El punto no es la sintaxis: es que leer y escribir en dos pasos deja
una rendija de milisegundos donde dos sesiones se quedan el mismo recurso — con noclobber
(`set -C` / sin `-Force`) la segunda escritura **falla**, y ese fallo es la señal correcta, no un
error a silenciar.

Contenido: `<TASK-ID> · <fase> · HH:MM`. Se suelta al terminar la pata que lo necesitaba, no al
cerrar la sesión — y el recurso (emulador, contenedor) se deja arriba, porque apagarlo le cuesta
el arranque a la siguiente tarea que lo use.

### 3. Cupo de sesiones → `limits`

Sube el cupo por evidencia medible (N tareas seguidas cerraron sin retrabajo, dentro del rango
estimado), nunca por sensación. La regla que sostiene todo: **si se acumula, se baja el
paralelismo — nunca se relaja una compuerta.**

### 4. Elegibilidad → `surfaces` + `schema_owners`

Dos tareas corren en paralelo si **ninguna depende de la otra** y su superficie es distinta (o
ambas vacías). Dos tareas que comparten superficie chocan **aunque estén en máquinas distintas** —
el caso peor es una migración: dos ramas la agregan cada una, mergean limpio en git, y la base
queda rota sin que nada avise.

---

## §11 · Multi-dev

El bloque `team` de §2 es el único mecanismo — un dev solo es una fila de ese mismo mecanismo, no
un modo aparte. Cada comando que toca estado resuelve identidad con `git config user.name` contra
`team`, y usa el `display_name` declarado ahí, nunca el nombre de git a secas si hay ambigüedad
entre dos personas con nombres parecidos. Cuando no matchea a nadie, el comando **pregunta**, no
adivina ni asume la primera fila.

Cada persona tiene su propio archivo de velocity (append-only, nunca lo edita otra persona) y,
si `git.personal_branches: true`, su propia rama base para las tareas — lo que le permite avanzar
sin esperar a que la otra persona libere nada, y encontrarse solo en el hop de integración.

---

## §12 · `.claude/settings.json` — versionado, curado

```json
{
  "permissions": {
    "allow": [
      "Read",
      "Grep",
      "Glob",
      "Bash(git *)",
      "Bash(gh *)",
      "Bash(npm *)",
      "Bash(node *)",
      "Bash(python *)",
      "Bash(pytest *)",
      "Bash(dotnet *)",
      "Bash(mvn *)",
      "Bash(go *)",
      "Bash(date *)",
      "Bash(ls *)",
      "Bash(cat .locks/*)",
      "Bash(rm .locks/*)",
      "WebSearch"
    ],
    "deny": [
      "Bash(rm -rf /*)",
      "Bash(git push --force *)"
    ]
  },
  "enableAllProjectMcpServers": false,
  "enabledMcpjsonServers": []
}
```

Nota de diseño: genéricos amplios (`Bash(git *)`, `Bash(npm *)`) en vez de decenas de entradas
hiper-específicas de un solo uso — eso es en lo que degeneró la allowlist del proyecto original,
un sedimento sin curar de 200+ entradas. Lo que **no** va en un `settings.json` versionado: rutas
absolutas de una máquina personal, comandos con datos de negocio embebidos, o cualquier entrada
que solo tuvo sentido una vez.

---

## §13 · `CLAUDE.md` y `README.md` de la raíz

### `CLAUDE.md` (plantilla)

```markdown
# Claude Code Context — <Nombre del proyecto>

Este archivo se auto-carga en cada sesión. Léelo completo aquí; no re-leas las fuentes que cita
sin necesidad — cárgalas solo cuando la tarea las requiera (ver §Disciplina de contexto).

## Equipo
Ver `devflow.config.yml` → `team`. La identidad de la sesión se resuelve con
`git config user.name` contra esa tabla — nunca un nombre a secas si hay ambigüedad.

## Estructura
| Ruta | Qué es |
|---|---|
| `<repo-1>/` | <kind> — <una línea> |
| `<repo-2>/` | <kind> — <una línea> |
| Raíz | Repo privado de workflow: docs, agentes, comandos, reportes locales |

## Fuentes de verdad
| Archivo | Qué contesta |
|---|---|
| `README.md` | Cómo trabajamos — el ritmo humano |
| `devflow.config.yml` | Qué está encendido y apagado |
| `workflow/TASK-SESSION.md` | Las fases y sus compuertas |
| `.claude/skills/*-standards/SKILL.md` | Reglas de código — leer solo el § Index |
| `docs/DECISIONS.md` | Decisiones por chat — la más nueva gana sobre el plan |
| `reports/velocity/VELOCITY-<dev>.md` | Una fila por sesión, append-only, **nunca se sincroniza** |

## Disciplina de contexto
Carga lo mínimo. `.claude/skills/*-standards/SKILL.md` se lee por su § Index; una sección
profunda se abre solo cuando su columna "ábrela cuando…" aplica, con `offset`+`limit`.

## Git
Ver `workflow/GIT-CONVENTIONS.md`. Resumen: `<type>/<TASK-ID>-<slug>` → `<main_branch>` (o los
tramos intermedios que `devflow.config.yml` tenga encendidos).

## Entorno
<credenciales de prueba, URLs de ambientes, puertos de servicios locales — sin secretos aquí;
apunta a dónde viven de verdad (.env, gestor de secretos)>
```

### `README.md` (plantilla)

```markdown
# Cómo trabajamos — <Nombre del proyecto>

**Para:** el equipo declarado en `devflow.config.yml` → `team`. Se abre primero, cada sesión.

## 1. Quién es quién
Ver `devflow.config.yml` → `team`.

## 2. El ritmo de una tarea, paso a paso
1. `/df-plan <TASK-ID>` — pega la tarea. El plan nace `en revisión`.
2. 🚦 Léelo y apruébalo — cambia el encabezado a `aprobado`, solo con tus palabras.
3. `/df-build <TASK-ID>` — corre las fases 0–7 en automático.
4. 🚦 Verificación en la superficie real (Fase 7) + recorrido para el dueño (Fase 7.5).
5. `/df-qa <TASK-ID>` — pasada independiente contra los criterios de aceptación.
6. 🚦 Commit, push, PR — con tu autorización explícita, cada vez (Fase 8).
7. `/df-review <PR>` — el otro (o tú mismo, si no hay segundo revisor) revisa.
8. Evidencia y cierre de la fila de velocity (Fases 9–10).

## 3. Cuántas tareas a la vez
Ver `devflow.config.yml` → `limits`. Sube el cupo por evidencia, nunca por sensación; si se
acumula, baja el paralelismo — nunca aflojes una compuerta.

## 4. Git
Ver `workflow/GIT-CONVENTIONS.md`.

## 5. Comandos
`/df-init` · `/df-plan` · `/df-build` · `/df-qa` · `/df-review` · `/df-security` (opcional) ·
`/df-pause` · `/df-resume` · `/df-status` · `/df-promote` (si aplica) · `/df-version` (opcional,
por repo) · `/df-report`

## 6. Referencias
`devflow.config.yml`, `workflow/TASK-SESSION.md`, `workflow/GIT-CONVENTIONS.md`,
`workflow/EVIDENCE-SPEC.md`, `docs/DECISIONS.md`.
```

---

## §14 · Verificación — cómo saber que la arquitectura quedó viva, no solo escrita

1. **Arranque en frío.** Carpeta vacía → prompt de §1.3 → deben existir los archivos de §1.1, la
   raíz es un repo git, y `git check-ignore -v reports/velocity/` responde (está ignorado).
2. **`/df-init` contra un repo real.** Debe detectar el stack, llenar `dev_command`/
   `test_command`/`lint_command` reales, y las standards deben citar `file:line` de ese repo —
   si salen genéricas sin ejemplo, la corrida falló.
3. **Una tarea de juguete de punta a punta.** Pegar un bug de dos líneas sin criterios → `/df-plan`
   debe derivarlos y proponerlos, dejar el plan `en revisión`, y `/df-build` debe **negarse** a
   correr sobre él. Aprobar → debe pedir evidencia `before`, correr tests, detenerse en Fase 8 a
   pedir autorización, y la fila de velocity debe seguir abierta hasta Fase 10.
4. **Compuertas de verdad.** Quitar la evidencia `before` y llegar a Fase 7 a mano: debe
   detenerse. Intentar `/df-build` con el plan sin aprobar: debe detenerse.
5. **Paralelismo.** Dos sesiones pidiendo el mismo lock: la segunda toma debe **fallar**, no
   sobrescribir. `/df-status` debe reportar ambas.
6. **Pause/resume.** `/df-pause` a media Fase 4 → `/df-resume` en sesión fresca reconstruye rama,
   WIP y fase sin preguntar nada que ya estuviera en `resume.md`.
7. **Segundo proyecto.** Clonar el repo de workflow en otra carpeta y correr `/df-init` con otro
   stack: comandos y agentes no necesitan edición, solo `devflow.config.yml` y las standards.

---

## §15 · Anexos

### `.gitignore`

```gitignore
# Reportes locales — NUNCA se sincronizan a ningún repo
reports/

# Repos de producto clonados dentro de la raíz — agrega uno por cada `repos[].path`
/acme-api/
/acme-web/

# Locks de recursos de una sola instancia — la carpeta se versiona vacía, su contenido no
.locks/*
!.locks/.gitkeep

# Secretos y entornos locales
.env
.env.*
!.env.example

# Worktrees hermanos (si isolation: worktree los deja fuera de la raíz, esta línea es redundante;
# si alguna vez se cortan dentro, esto los cubre)
/*-[A-Z0-9]*-worktree/
```

### `scripts/df.sh` (POSIX — macOS/Linux)

```bash
#!/usr/bin/env bash
# Helpers de DevFlow — equivalentes, no traducción línea a línea de df.ps1.
set -euo pipefail

lock_take() {  # $1 = nombre del recurso, $2 = "<TASK-ID> · <fase>"
  local name="$1" label="$2"
  if [ -f ".locks/$name" ]; then
    echo "Tomado: $(cat ".locks/$name")"; return 1
  fi
  ( set -C; echo "$label · $(date '+%H:%M')" > ".locks/$name" ) || { echo "Colisión al tomar el lock"; return 1; }
}

lock_release() {  # $1 = nombre del recurso
  rm -f ".locks/$1"
}

worktree_new() {  # $1 = repo, $2 = TASK-ID, $3 = slug, $4 = rama-base
  local repo="$1" task="$2" slug="$3" base="$4"
  git -C "$repo" fetch origin
  git -C "$repo" checkout "$base" && git -C "$repo" pull --ff-only
  git -C "$repo" worktree add -b "fix/${task}-${slug}" "../${repo}-${task}" "$base"
}
```

### `scripts/df.ps1` (PowerShell — Windows)

```powershell
# Helpers de DevFlow — equivalente funcional de df.sh, no una traducción literal.

function DF-LockTake {
    param([string]$Name, [string]$Label)
    $path = ".locks\$Name"
    if (Test-Path $path) {
        Write-Host "Tomado: $(Get-Content $path)"
        return $false
    }
    try {
        New-Item -Path $path -ItemType File -Value "$Label · $(Get-Date -Format 'HH:mm')" -ErrorAction Stop | Out-Null
        return $true
    } catch {
        Write-Host "Colisión al tomar el lock"
        return $false
    }
}

function DF-LockRelease {
    param([string]$Name)
    Remove-Item -Path ".locks\$Name" -Force -ErrorAction SilentlyContinue
}

function DF-WorktreeNew {
    param([string]$Repo, [string]$Task, [string]$Slug, [string]$Base)
    git -C $Repo fetch origin
    git -C $Repo checkout $Base
    git -C $Repo pull --ff-only
    git -C $Repo worktree add -b "fix/$Task-$Slug" "../$Repo-$Task" $Base
}
```

### Tabla de correspondencia — proyecto original → DevFlow

| Proyecto original | DevFlow (este blueprint) |
|---|---|
| `CLAUDE.md` (prosa con toda la config) | `devflow.config.yml` (declarativo) + `CLAUDE.md` (corto, apunta ahí) |
| Subagentes inline en `TASK-SESSION.md`/`AUTOMATION-STRATEGY.md` | `.claude/agents/*.md`, archivos independientes |
| Comandos con el nombre del cliente en el prefijo (`<cliente>-handoff/pause/resume/promote/review/checkpoint`) | `df-plan/build/pause/resume/promote/review/status` |
| `APP-TASK-SESSION.md` (10 fases) | `workflow/TASK-SESSION.md` (11 fases — se agregó QA como fase propia vía `/df-qa`) |
| `APP-CODING-STANDARDS.md` (un solo stack, Expo/RN) | `.claude/skills/*-standards/` + `stacks/*.md` (agnóstico, expandido por `/df-init`) |
| `reports/velocity/*.md` (sin gitignore porque la raíz no era repo) | `reports/velocity/*.md` — **gitignoreado por contrato**, la raíz sí es repo |
| `build-paquete-drive.py` + `MANIFEST.txt` + `sync-check.py` | No existen — `git pull` en la raíz-repo es la sincronización |
| Nombres propios del equipo hardcodeados en la prosa | `devflow.config.yml` → `team[]`, cualquier número de personas |
| `.locks/android`, `.locks/ios-<UDID>` | `.locks/<recurso>` genérico — cualquier recurso de una sola instancia |
