---
name: df-init
description: >-
  Detecta el stack de cada repo, completa su entrada en devflow.config.yml y escribe las standards
  profundas leyendo el repo real. Se corre después de clonar un repo dentro de la raíz — la
  primera vez, y de nuevo cada vez que agregues uno. Úsalo cuando se clone o agregue un repo
  dentro del workspace, o pidan detectar el stack o generar las standards de un repo («ya cloné la
  api», «prepara este repo»).
argument-hint: "[nombre-de-repo opcional]"
allowed-tools: Read, Grep, Glob, Write, Edit, Bash(git *), Bash(gh auth status), Bash(ls *), Bash(cat *), AskUserQuestion
---

## Qué hace

1. Verifica `gh auth status` — si falla, se detiene y pide autenticar antes de continuar.
2. Para cada repo en `devflow.config.yml` → `repos[]` (o solo el que venga en `$ARGUMENTS`):

   - **Detecta el stack por sus archivos marcadores.** Los que este template ya conoce:

     | Marcador | Stack |
     |---|---|
     | `package.json` + `nest-cli.json` | `node-nest` |
     | `package.json` con `next` | `react-next` |
     | `package.json` con `react-native`/`expo` | `react-native` |
     | `package.json` con `vue`/`nuxt` | `vue` |
     | `*.csproj` / `*.sln` | `dotnet` |
     | `pom.xml` / `build.gradle` | `java-spring` |
     | `go.mod` | `go` |
     | `requirements.txt` / `pyproject.toml` | `python-fastapi` (o Django/Flask — ver abajo) |

     **Si el stack no está en la tabla, no lo fuerces al más parecido.** Django no es FastAPI,
     Laravel no es Spring, y una regla que no corresponde se desobedece con razón — y de ahí en
     adelante se desobedecen todas. Copia `templates/STACK-SKILL-PLANTILLA.md` como
     `.claude/skills/stack-<stack>/SKILL.md`, llénalo **leyendo el repo** (no de memoria), y usa ese nombre en
     `repos[].stack`. Son diez minutos y es lo que hace que este workspace sirva para el
     siguiente proyecto, sea del lenguaje que sea.

   - **Escribe los comandos reales** (`dev_command`, `test_command`, `lint_command`) leídos de
     `package.json`, `Makefile`, `pyproject.toml`, `*.csproj` o el equivalente del stack. **Reales,
     no los que "deberían" estar:** si el repo no tiene runner de pruebas, la llave queda en `null`
     y lo dices — con `test_command: null` la Fase 6 no tiene nada que correr, y eso hay que
     saberlo antes, no en medio de una tarea.

   - **Escribe las standards profundas de ESE repo**, en
     `CODING-STANDARDS-<KIND>-<repo>.md`, dentro de la carpeta de skill que corresponde a su
     `kind`:

     | `kind` | Carpeta |
     |---|---|
     | `backend` | `.claude/skills/backend-standards/` |
     | `frontend`, `mobile` | `.claude/skills/frontend-standards/` |
     | `infra`, `data`, `other` | `.claude/skills/general-standards/` |

     Parte del `SKILL.md` de esa carpeta y de la plantilla de stack, y **exprésalo en los términos
     de ese repo**: cada no-negociable termina citando al menos un `archivo:línea` de este
     proyecto. Si un principio se cumple aquí con otro mecanismo (un `FormRequest` en vez de un
     DTO, un `serializer` en vez de un schema), **escribe el mecanismo de este repo** — la regla
     es el principio, no la sintaxis del ejemplo genérico. Si un principio **no aplica** a este
     stack, dilo con su razón; no lo borres ni finjas que se cumple. Y si no encuentras ejemplo
     real de una regla que sí aplica, déjala marcada
     `[sin ejemplo local — verificar la primera vez que aplique]`.

   - **Si `kind: other` y `verify_surface` está en `null`, pregúntalo.** Ese repo no puede entrar
     al flujo sin saber qué se ejecuta para comprobar que un cambio quedó.

3. Si `.locks/`, `docs/tasks/`, `reports/velocity/`, `reports/rework/` no existen, los crea
   (o corre `bash scripts/bootstrap.sh`, que hace eso y además verifica).
4. Verifica que `.gitignore` excluye cada `repos[].path`, sus worktrees (`<repo>-*/`) y toda la
   carpeta `reports/` — `git check-ignore -v reports/velocity/` debe responder; si no, corrígelo.
5. **Reporta**: qué stack detectó por repo, qué comandos quedaron configurados, qué reglas
   quedaron sin ejemplo local, y **qué llaves quedaron en `null`** — esas tres listas son el
   valor de esta corrida, no el "listo".

## Lo que NO hace

- No sobreescribe `.claude/skills/df-*/` ni `.claude/agents/` — esos son el mecanismo, no la config.
  Lo mismo con los `SKILL.md` genéricos: escribe los `CODING-STANDARDS-*`, no los toca a ellos.
- No inventa un ejemplo de código que no exista en el repo real, solo para "llenar" una regla.
- No mete un stack a la fuerza en la plantilla más parecida. Si no está, se crea desde el molde.
- No cambia `kind` por su cuenta: si el que dice la config no cuadra con lo que ve en el repo, lo
  dice y pregunta.
