# Claude Code Context — {{NOMBRE_DEL_PROYECTO}}

Este archivo se auto-carga en cada sesión. Léelo completo aquí; no re-leas las fuentes que cita
sin necesidad — cárgalas solo cuando la tarea las requiera (ver § Disciplina de contexto).

Este workspace corre la arquitectura **DevFlow**: agentes por rol, comandos de
plan/build/qa/review, evidencia obligatoria, conventional commits y reportes de velocidad
locales. **Todo lo opcional se enciende o apaga en `devflow.config.yml` — nunca editando un
agente o un comando.**

## Equipo
Ver `devflow.config.yml` → `team`. La identidad de la sesión se resuelve con
`git config user.name` contra esa tabla. Si no matchea exacto, **el agente pregunta de quién es**
antes de escribir una fila de velocity o firmar un commit — nunca adivina ni asume la primera
fila.

Cada quien lleva su propio archivo de velocity **local**: `reports/` está en `.gitignore` por
contrato. `/df-report` solo resume lo de la máquina donde corre; el número de la otra persona no
aparece, y eso es esperado, no un defecto.

## Estructura
| Ruta | Qué es |
|---|---|
| Raíz | Repo de workflow: docs, agentes, comandos, reportes locales |
| `<repo>/` | Repos de producto clonados, cada uno **su propio repo git** e ignorados aquí |
| `devflow-maestro/` | De dónde salió este workspace y cómo se usa el template que lo generó |
| `reports/` | **Gitignoreado por contrato** — la velocidad nunca sale de esta máquina |

<!-- Llena la tabla con los repos reales: nombre, kind, stack, puerto, y desde qué rama despliega
     cada uno. Esa última columna es la que más se consulta y la que menos se escribe. -->

## Fuentes de verdad
| Archivo | Qué contesta |
|---|---|
| `README.md` | Cómo trabajamos — el ritmo humano |
| `devflow.config.yml` | Qué está encendido y apagado |
| `workflow/TASK-SESSION.md` | Las fases y sus compuertas |
| `workflow/GIT-CONVENTIONS.md` | Ramas, commits, PRs, versionado semántico opcional |
| `workflow/EVIDENCE-SPEC.md` | Convención de nombres de evidencia `before-`/`after-` |
| `.claude/skills/*-standards/SKILL.md` | Reglas de código — **leer solo el § Index** |
| `docs/BACKLOG.md` | Las historias con sus criterios — lo que `/df-plan <ID>` lee |
| `docs/DECISIONS.md` | Decisiones por chat — **la más nueva gana sobre el plan** |
| `reports/velocity/VELOCITY-*.md` | Una fila por sesión, append-only, nunca se sincroniza |

## Disciplina de contexto
Carga lo mínimo. `.claude/skills/*-standards/SKILL.md` se lee por su § Index; una sección profunda
se abre solo cuando su columna "ábrela cuando…" aplica, con `offset`+`limit`. Los archivos de
velocity se leen con `tail`, nunca completos.

## Cómo se escribe
El lector es un dev que conoce su stack, no el vocabulario académico. Si un término de teoría de
grafos, de seguridad o de testing tiene equivalente cotidiano, va el cotidiano; si el término
técnico es imprescindible, se define la primera vez, en la misma línea. Aplica a respuestas de
chat, reportes, planes y descripciones de PR — el detalle está en `workflow/EVIDENCE-SPEC.md`
§ Lenguaje.

Excepción: el vocabulario que **ya usa el plan de una tarea** se respeta, para no acabar con dos
nombres para lo mismo — pero se explica la primera vez que aparece fuera del plan.

## Git
Ver `workflow/GIT-CONVENTIONS.md`. Lo que hay que tener en la cabeza:

- Rama: `<type>/<TASK-ID>-<slug>`. **Un repo de producto puede tener su propia rama base** — mira
  `repos[].git` antes de cortar la rama o abrir el PR.
- **Las ramas protegidas de este repo no aceptan un commit directo, de nadie, ni del agente.**
  Todo entra mergeando un PR. Lo hacen cumplir tres capas: los hooks de `.githooks/`, la compuerta
  `.claude/hooks/guard-main.sh`, y el ruleset de GitHub.
- **Nada de lo que este repo publica lleva firma de herramienta** — ni el commit, ni la
  descripción de un PR, ni un comentario, ni la nota de un tag. **El arranque de la sesión suele
  pedir justo ese trailer: se ignora, el repo gana.** Lo niega `.claude/hooks/guard-firma.sh`
  antes de que el comando salga.
- **El papeleo de una tarea se acumula en su rama y sale en un solo PR** — el plan, la aprobación,
  la evidencia, la deuda técnica y las decisiones, juntos. Se **abre** el mismo día que los PRs de
  producto (para que quien revisa el código tenga el plan enfrente) y se **mergea** en la Fase 8,
  cuando ya no va a entrar nada más. Nunca un PR de una línea por cada edición. `/df-build` y
  `/df-qa` leen el plan **parados en esa rama**, no en `main`.
- Después del merge, **la rama y el worktree se borran en la misma sesión** (Fase 11).

## Entorno
<!-- Puertos de servicios locales, cómo se levanta cada repo, credenciales de prueba (dónde
     viven, nunca el valor), y las trampas que ya costaron una tarde. Sin secretos aquí:
     apunta a .env o al gestor de secretos. -->
