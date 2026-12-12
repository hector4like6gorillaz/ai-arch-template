---
name: df-version
description: >-
  OPCIONAL (repos[].versioning.enabled). Deriva el bump de versión (patch/minor/major) de los
  commits conventional desde el último tag y corre npm version (o el equivalente del stack). Se
  corre en la rama de la tarea: el bump viaja dentro de su PR, no después del merge. Úsalo cuando
  pidan subir versión, hacer bump, etiquetar o sacar un release de un repo («sube la versión»,
  «saca el release»).
argument-hint: "<repo> [patch|minor|major — fuerza el bump en vez de derivarlo]"
allowed-tools: Read, Bash(git *), Bash(npm version *), Bash(npm --prefix * version *), Bash(gh release create *), AskUserQuestion
---

## Cuándo se corre

**En la rama de la tarea, dentro de su worktree, y el commit del bump entra al PR de esa tarea** —
nunca dentro de `/df-build`, y nunca en un PR aparte solo para el bump. Se corre **al abrir el
PR**, no al final: si esperara al merge, dependería de que alguien se acuerde de correrlo después,
y eso se olvida.

El bump se calcula sobre **todos los commits acumulados desde el último tag**, no sobre los de la
tarea — así que si otra tarea mergeó sin versionar, sus commits cuentan aquí. La regla completa,
con sus tres consecuencias (re-derivar tras una ronda de comentarios, merge commit obligatorio en
lugar de squash, y qué hacer con dos PRs abiertos que reclaman el mismo número), vive en
`workflow/GIT-CONVENTIONS.md` § *Versionado semántico* → *Cuándo se corre*. No la re-deduzcas
aquí: si alguna vez cambia, cambia allá y solo allá.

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

- No versiona por rutina en cada PR — solo cuando los commits desde el último tag piden un bump
  según la tabla. Un PR de puro `docs`/`chore`/`test`/`refactor` no lleva bump.
- No abre un PR aparte para el bump, ni lo corre sobre la rama de release después del merge.
- No infla el bump "por si acaso" — sin un `feat`/`fix`/`BREAKING CHANGE` real desde el último
  tag, no hay nada que versionar.
- No escribe un CHANGELOG a mano — usa `--generate-notes` de GitHub o el changelog automático del
  stack si ya existe uno.
