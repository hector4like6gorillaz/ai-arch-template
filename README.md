# ai-arch-template

**Un workspace de desarrollo asistido por IA, listo para copiarse.** Descárgalo, renómbralo,
corre un comando, y tienes la misma arquitectura de trabajo funcionando sobre cualquier proyecto:
web, API, móvil, infraestructura, datos — en cualquier lenguaje.

> Este archivo es el manual **del template**. Cuando corras `/df-setup`, se mueve a
> `devflow-maestro/COMO-USAR-EL-TEMPLATE.md` y en su lugar queda el README de tu proyecto.

---

## Qué resuelve

Un agente que escribe código rápido no es el problema. El problema es lo que pasa alrededor:

| Sin esto | Con esto |
|---|---|
| "Ya quedó" sin que nadie haya visto el síntoma desaparecer | La Fase 7 exige la superficie real, y la evidencia se commitea |
| Un test escrito después del fix, que habría pasado igual sin él | La Fase 6 lo verifica apartando el fix con `git stash` |
| El agente comitea y pushea porque "todo salió verde" | La Fase 8 pide autorización explícita, cada vez |
| Nadie sabe cuánto tardó nada de verdad | Una fila de velocity por sesión, con la estimación al lado |
| Dos tareas en paralelo pisándose la misma base de datos | Locks atómicos + `surfaces`, que son mecanismos, no acuerdos de palabra |
| Reglas de código que el agente ignora porque son genéricas | `/df-init` las reescribe citando `archivo:línea` de tu repo |

La idea de fondo: **una compuerta que se puede pasar afirmando que está bien no es una compuerta.**
Cada una exige algo concreto y verificable, y cuando algo se acumula la respuesta es bajar el
paralelismo — nunca aflojar una compuerta.

---

## Lo que necesitas

Tres cosas, y nada más obligatorio:

| | Para qué | Comprobar |
|---|---|---|
| **git** | todo | `git --version` |
| **gh** (GitHub CLI), autenticado | PRs, reviews, rulesets | `gh auth status` |
| **jq** | las compuertas del agente **no funcionan sin él** | `jq --version` |
| Claude Code | correr los comandos `/df-*` | |

Sobre `jq`: `.claude/hooks/guard-main.sh` y `guard-firma.sh` lo usan para leer el comando que está
por ejecutarse. Sin `jq` no fallan ruidosamente — **dejan pasar todo**, que es peor. Instálalo:
`brew install jq` (macOS) · `sudo apt install jq` (Debian/Ubuntu) · `winget install jqlang.jq`.

Todo lo demás —Jira, un MCP de tickets, un emulador, un escáner de seguridad— es opcional y se
declara en `devflow.config.yml`.

En Windows los hooks son bash y corren dentro de Git Bash, que viene con Git for Windows. Los
scripts tienen su equivalente `.ps1`.

---

## Cómo se usa: de cero a trabajando

### 1. Trae una copia y renómbrala

Este template **no se clona con `git clone` para trabajar encima**: se copia. Cada proyecto es un
repo nuevo, con su propio historial.

```bash
# Opción A — desde GitHub, con "Use this template" (lo más limpio: historial nuevo desde cero)
gh repo create mi-org/ai-arch-mi-proyecto --template <tu-usuario>/ai-arch-template --private
git clone git@github.com:mi-org/ai-arch-mi-proyecto.git
cd ai-arch-mi-proyecto

# Opción B — copiando la carpeta, si todavía no hay repo remoto
cp -R ai-arch-template ai-arch-mi-proyecto
cd ai-arch-mi-proyecto
rm -rf .git && git init
```

**El nombre de la carpeta importa.** Los hooks lo usan en sus mensajes y `/df-setup` lo propone
como default del proyecto — no hay ningún archivo donde haya que escribirlo a mano para que la
protección funcione.

### 2. Comprueba a dónde apunta el remoto

```bash
git remote get-url origin
```

Si todavía apunta al template, **cámbialo antes de comitear nada**:
`git remote set-url origin <url-del-repo-nuevo>`. Es el único error de este proceso sin arreglo
barato: se descubre cuando ya hay diez commits del proyecto en el historial del template.

### 3. Abre Claude Code en la carpeta y corre `/df-setup`

```
/df-setup
```

Pregunta lo mínimo —nombre del proyecto, tu nombre de git, rama principal, idioma del producto,
qué repos vas a clonar— y con eso:

- llena `devflow.config.yml` (no queda ni un `{{MARCADOR}}`),
- escribe el `README.md` y el `CLAUDE.md` de tu proyecto,
- llena la regla de idioma en las standards,
- corre `scripts/bootstrap.sh`: crea `reports/`, prende los hooks, y **verifica** que `reports/`
  quedó ignorado y que `jq` está,
- deja escrita la primera entrada de `docs/DECISIONS.md`.

Si prefieres a mano: `bash scripts/bootstrap.sh` hace la mitad mecánica, y el resto es editar
`devflow.config.yml` buscando `{{`.

### 4. Clona tus repos dentro

```bash
git clone <url> ./mi-api
```

Y tres cosas por cada uno:

1. **Dos líneas en `.gitignore`**: `mi-api/` y `mi-api-*/` (la segunda es para los worktrees por
   tarea; si se te olvida, el primer worktree aparece como cambios sin comitear del workflow).
2. **Una entrada en `repos[]`** de `devflow.config.yml`.
3. **`/df-init mi-api`** — detecta el stack, llena los comandos reales de test/lint/dev, y escribe
   las standards de ese repo citando `archivo:línea` suyos.

### 5. Trabaja

```
/df-plan TASK-01      → el plan nace «en revisión»
    ...lo lees y escribes «aprobado» con tus palabras
/df-build TASK-01     → fases 0–7, deteniéndose en cada compuerta
/df-qa TASK-01        → verificación independiente contra los criterios
    ...autorizas el commit y el PR
/df-review mi-api 12  → revisión, merge, cierre de velocity y limpieza
```

---

## Cómo está armado

```
ai-arch-mi-proyecto/
├── .claude/
│   ├── agents/        10 agentes por rol — quién hace qué y qué evidencia deja
│   ├── commands/      13 comandos /df-* — el ritmo de trabajo
│   ├── hooks/         2 compuertas que frenan al agente antes de que ejecute
│   ├── skills/        reglas de código: 3 de standards + stacks/ por framework
│   └── settings.json  allowlist curada + declaración de los hooks
├── .githooks/         pre-commit y pre-push — la misma regla, del lado de git
├── docs/
│   ├── tasks/<TASK-ID>/   plan.md · qa-report.md · evidence/ · resume.md
│   ├── BACKLOG.md         las historias con sus criterios
│   ├── DECISIONS.md       lo que se decidió por chat — la más nueva gana
│   └── CODE_STANDARDS/    documentos largos por stack
├── reports/           ⚠️ GITIGNOREADO — velocity y rework, solo en tu máquina
├── scripts/           bootstrap, hooks, locks, worktrees
├── templates/         de dónde salen VELOCITY, REWORK, TECH-DEBT y los README
├── workflow/          TASK-SESSION (el motor) · GIT-CONVENTIONS · EVIDENCE-SPEC
├── devflow-maestro/   el blueprint original y el changelog del template
├── devflow.config.yml ← el conmutador: TODO lo opcional se apaga aquí
├── CLAUDE.md          contexto que Claude Code auto-carga cada sesión
└── <repos de producto clonados dentro, gitignoreados aquí>
```

**El principio de layout:** la raíz es un repo privado y versionado; los repos de producto viven
dentro, ignorados desde la raíz. Un `git pull` en la raíz le da a cualquiera del equipo la última
versión de agentes, comandos y reglas — sin pasar un archivo a mano.

---

## Las tres cosas que lo hacen funcionar

### 1. El motor de fases, con compuertas de verdad

`workflow/TASK-SESSION.md` — 12 fases. Cinco son compuertas y **no se pasan afirmando que están
bien**:

| Fase | Exige |
|---|---|
| **3** | Reproducir el síntoma y guardar la evidencia `before-*` **antes** de tocar código |
| **6** | Un test que falla sin el fix, verificado apartándolo con `git stash` |
| **7** | Consumir la superficie real — el endpoint, el navegador, el dispositivo, el `apply` |
| **7.9** | Que QA haya corrido, o que el dueño sepa que no corrió, **antes** del commit |
| **8** | Autorización explícita para el commit/push/PR, cada vez |

### 2. Todo lo opcional vive en un archivo

`devflow.config.yml`. Agentes, compuertas, límites de paralelismo, ramas protegidas, versionado
por repo, de dónde entran las tareas. **Nunca se edita un agente o un comando para desactivar
algo** — eso es lo que hace que el siguiente proyecto herede decisiones que no tomó.

Y el nombre del proyecto vive en un solo lugar, con esta precedencia:

```
$DEVFLOW_PROJECT_NAME  →  devflow.config.yml → project.name  →  el nombre de la carpeta
```

La variable de entorno sirve para apuntar el mismo workspace a otro proyecto sin editar la config
ni ensuciar el diff.

### 3. Las reglas son la forma, no la ley de un lenguaje

Las skills de standards (`backend`, `frontend`, `general`) traen **principios**: vacío no es cero,
ninguna prueba consagra el defecto, nunca fallar en silencio, todo mock dice quién lo reemplaza.
Los ejemplos están en algún lenguaje porque hay que escribirlos en alguno — **la regla es el
principio, no la sintaxis.**

Lo específico vive en dos capas debajo:

- `.claude/skills/stacks/<stack>.md` — las trampas del framework. Vienen ocho
  (`node-nest`, `react-next`, `react-native`, `vue`, `dotnet`, `java-spring`, `python-fastapi`,
  `go`) y **`_PLANTILLA.md` es el molde para el tuyo** — Django, Laravel, Rails, Flutter, Rust,
  lo que sea. Diez minutos.
- `CODING-STANDARDS-<KIND>-<repo>.md` — lo escribe `/df-init` **leyendo tu repo**, citando
  `archivo:línea` reales. Una regla sin cicatriz local no se obedece.

Si un principio no aplica a tu stack, se dice con su razón. No se borra, y tampoco se finge que se
cumple.

---

## Sin distinción de frontend, backend o tecnología

Lo que decide cómo se trabaja un repo es su `kind`, y lo que cambia entre uno y otro es **cómo se
verifica, nunca si se verifica**:

| `kind` | Agente | Su Fase 7 exige |
|---|---|---|
| `backend` | `backend-dev` | El endpoint/CLI consumido de verdad, en `.txt` que diffea |
| `frontend` | `frontend-dev` | Captura del navegador real |
| `mobile` | `mobile-dev` | Captura de dispositivo o emulador, con turno en `.locks/` |
| `infra` | `generic-dev` | El `plan`/`apply` real, con su salida completa |
| `data` | `generic-dev` | Los conteos o el muestreo, antes y después |
| `other` | `generic-dev` | Lo que declare `verify_surface` — **obligatorio para este kind** |

Ese último renglón es el que cierra el agujero por donde se cuela el trabajo sin compuertas: *"es
solo un script"*, *"es solo un pipeline"*. Un repo `other` sin `verify_surface` no arranca.

---

## Seguimiento: cómo sabes si esto sirve

Tres archivos, todos locales, ninguno se sincroniza:

- **`reports/velocity/VELOCITY-<persona>.md`** — una fila por sesión, append-only, con las horas
  reales al lado de la estimación del plan. La estimación **nunca se edita**: la brecha es el
  propósito del archivo.
- **`reports/rework/REWORK.md`** — cada tarea que volvió después de review, de QA o de producción,
  y **en qué fase se debió cazar**. Es la única métrica que dice si las compuertas sirven o son
  teatro. Si una fase se repite mucho en esa columna, esa compuerta está floja.
- **`/df-status`** — lo que está vivo ahora: tareas, ramas, worktrees, PRs por repo, locks
  tomados, y cuánto paralelismo queda contra `limits`.

Lo que **no** se guarda en archivo: latencia de PRs, WIP, cola de revisión. Se calculan en el
momento desde `git`/`gh` — guardarlos crea una segunda fuente de verdad que se desincroniza con la
primera.

---

## Las tres capas que protegen la rama principal

La rama protegida del repo de workflow no acepta un commit directo. De nadie, ni del agente.

| Capa | Frena a | Se puede saltar |
|---|---|---|
| `.githooks/pre-commit` y `pre-push` | Cualquier persona, en su máquina | Sí — con `--no-verify`, o si nunca corrió el instalador |
| `.claude/hooks/guard-main.sh` | Claude, en cualquier comando | No desde la sesión; también niega el `--no-verify` |
| Ruleset de GitHub | Todos, incluido quien empuje a mano | **No** — es la única infranqueable |

**Ninguna trae el nombre del proyecto ni la rama escritos adentro**: los leen de
`devflow.config.yml` a través de `scripts/df-config.sh`. Por eso el template sobrevive a que lo
renombres y a que un proyecto trabaje sobre `develop`.

La tercera hay que aplicarla a mano una vez por repo — el comando está en
`workflow/GIT-CONVENTIONS.md` § La capa de GitHub. Vale la pena el primer día.

Hay una cuarta compuerta, `guard-firma.sh`: **nada de lo que el repo publica lleva firma de
herramienta** — ni el commit, ni la descripción de un PR, ni un comentario. Existe porque el
arranque de una sesión de Claude Code suele pedir justo ese trailer, y un documento no le gana a
una instrucción que llega en cada sesión. Se apaga en
`workspace_repo.policy.no_tool_signature: false` si tu proyecto sí la quiere.

---

## Qué tocar y qué no

| | |
|---|---|
| **Toca siempre** | `devflow.config.yml`, `docs/BACKLOG.md`, `docs/DECISIONS.md`, los `CODING-STANDARDS-*` que genera `/df-init` |
| **Toca cuando aprendas algo** | Las skills de standards y los documentos de `workflow/` — **con el caso que lo motivó escrito**. Una regla sin la cicatriz que la explica se desobedece en la primera prisa |
| **Casi nunca** | `.claude/agents/` y `.claude/commands/` — son el mecanismo, y es el mismo para cualquier proyecto. Si te dan ganas de editarlos para apagar algo, la respuesta está en la config |
| **Nunca** | Quitar una compuerta porque estorbó una vez. Si estorba de verdad, apágala en `gates` — declarado, con su razón en `DECISIONS.md` |

---

## Mantener el template

Este template es un repo vivo: lo que aprendes en un proyecto vuelve aquí y lo hereda el
siguiente.

1. Arregla la regla **en el proyecto** donde la aprendiste, con el caso escrito.
2. Tráela al template, quitándole lo que sea del cliente.
3. Anótala en `devflow-maestro/CHANGELOG-TEMPLATE.md`, para que los proyectos ya instanciados
   sepan qué pueden traerse.

Lo que **no** se trae: nombres de clientes, rutas de un repo específico, decisiones que solo
tenían sentido en ese contexto. Si al quitarlas la regla se queda sin ejemplo, escríbele uno
neutro — una regla sin ejemplo no se entiende.

---

## De dónde salió esto

`devflow-maestro/ARQUITECTURA-DEVFLOW.md` es el blueprint que generó la primera instancia: la
arquitectura contada como instrucciones ejecutables, con el porqué de cada decisión. Está destilado
de un workspace que corrió meses en producción.

`devflow-maestro/DELTA-vs-BLUEPRINT.md` dice qué trae este template que el blueprint todavía no —
las fases 7.9 y 11, las tres capas de protección, el `kind` agnóstico, y `/df-setup`. Léelo antes
de tomar el blueprint como la última palabra.
