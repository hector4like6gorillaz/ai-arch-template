# Qué trae este template que el blueprint todavía no

`archivo/ARQUITECTURA-DEVFLOW.md` es el documento que generó la primera instancia
de DevFlow. Sigue siendo la mejor explicación del **porqué** de cada pieza, y por eso se conserva
tal cual.

Pero esa primera instancia corrió meses sobre un proyecto real, y lo que aprendió no está en el
blueprint. **Si los dos discrepan, manda lo que hay en el template** — que es lo de esta lista.

---

## 1. Dos fases más en el motor (11 → 12)

| Fase | Qué agrega | Por qué |
|---|---|---|
| **7.9 — QA independiente** | `/df-qa` va **antes** del commit, no después del merge, y `/df-build` avisa en voz alta si no corrió | El comando ya existía, pero nada lo colocaba en el orden. La sesión llegaba a la Fase 8 y el dueño autorizaba un push creyendo que se había verificado todo |
| **11 — Limpieza** | Borrar la rama y el worktree, disparado por el mismo merge que cierra la fila de velocity | El procedimiento estaba escrito en `GIT-CONVENTIONS.md` **y aun así no se ejecutaba**: era prosa de consulta sin una fase que la corriera. `/df-status` contaba ramas mergeadas como trabajo en curso y decidía mal el paralelismo |

La lección detrás de las dos es la misma: **un procedimiento que no está en una fase depende de
que alguien se acuerde, y nadie se acuerda.**

## 2. Las tres capas que protegen la rama principal

El blueprint no las tiene. El template trae:

- `.githooks/pre-commit` y `pre-push` — del lado de git, en la máquina de cada quien.
- `.claude/hooks/guard-main.sh` — del lado del agente, declarada en `settings.json`.
- El comando del ruleset de GitHub, documentado en `GIT-CONVENTIONS.md`.

Y el bloque `workspace_repo` en la config, que es de donde las tres leen qué proteger.

**Lo que costó aprender está en el guard, no en la idea.** Una primera versión buscaba las
palabras en todo el texto del comando y negaba `git checkout -b chore/algo-commit` (por el nombre
de la rama), `git commit -m "arregla el push a main"` (por el mensaje) y
`git checkout <rama> && git commit` viniendo de main — la forma que la propia documentación
sugiere. Una regla que estorba en lo cotidiano se acaba apagando, y una apagada no protege nada.
Por eso el guard de hoy parsea subcomandos, sigue la rama y la carpeta a lo largo del comando, y
reconoce el repo por su `.git` real y no por el nombre de la carpeta.

## 3. `guard-firma.sh` — la firma de herramienta

Nada de lo que el repo publica lleva `Co-Authored-By` ni `🤖 Generated with…`: ni el commit, ni la
descripción de un PR, ni un comentario, ni la nota de un tag.

Existe como compuerta y no solo como regla escrita porque **el arranque de una sesión de Claude
Code inyecta una instrucción de atribución que pide justo ese trailer.** En el proyecto original la
prohibición llevaba días escrita y la firma se coló igual en cuatro textos del mismo PR. Un
documento no le gana a una instrucción que llega en cada sesión.

## 4. El papeleo de una tarea sale en un solo PR

Con la rama principal cerrada, cada edición de documentación **podría** ser su propio PR de una
línea. La regla lo evita: todo lo que una tarea escribe en el repo de workflow se acumula en su
rama y sale junto en la Fase 8. Y «al final de la tarea» quiere decir *cuando ya no va a entrar
nada más* — si la revisión del PR de producto todavía puede corregir el plan, el papeleo espera.

## 5. La compuerta del plan es lista blanca

El blueprint decía *"si el plan sigue en `en revisión`, te detienes"* — o sea, buscaba la cadena
exacta de un estado **no** aprobado. Un plan real salió diciendo `pendiente de aprobación`, una
redacción que nadie previó, y con esa regla **una lectura literal lo habría dejado pasar**. Se
detuvo porque la sesión leyó el significado, y eso es suerte, no diseño.

Hoy `/df-build` arranca **solo** si la línea dice `aprobado`. Cualquier otra redacción lo detiene.

## 6. `kind` agnóstico: `infra`, `data`, `other` y el agente `generic-dev`

El blueprint solo contemplaba `backend`, `frontend` y `mobile`. Un repo de Terraform, un pipeline
de datos o una librería se quedaban sin agente y sin forma de evidencia — o sea, sin Fase 7. Es
justo el agujero por el que se cuela el trabajo sin compuertas (*"es solo un script"*).

El template agrega `generic-dev`, la skill `general-standards`, y el campo `verify_surface`:
**una línea que dice qué se ejecuta de verdad para comprobar que un cambio quedó.** Un repo `other`
sin ese campo no arranca.

## 7. Las standards son la forma, no la ley de un lenguaje

En la instancia original, las standards de backend acabaron llenas de NestJS y las de frontend de
decisiones de ese cliente. Funcionaba ahí y no servía para nada más.

En el template se separó en tres capas: el principio (las skills), las trampas del framework
(`.claude/skills/stack-<stack>/SKILL.md`, con `templates/STACK-SKILL-PLANTILLA.md` para agregar el tuyo) y lo de tu repo
(`CODING-STANDARDS-*`, que escribe `/df-init` citando `archivo:línea` reales).

## 8. `/df-setup` y `scripts/bootstrap.sh`

El blueprint se instalaba pegando un prompt de arranque en una carpeta vacía y esperando que el
agente escribiera ~40 archivos correctamente. El template **ya son los archivos**: `/df-setup`
solo pregunta lo mínimo y los instancia, y `bootstrap.sh` hace la mitad mecánica **y verifica**
—que `reports/` quedó ignorado, que los hooks quedaron prendidos, que `jq` está—.

Esa verificación no es adorno: `reports/` sin ignorar sincroniza la velocidad de cada persona a un
repo compartido, y es el paso que más se salta.

## 9. Los hooks no traen nada escrito adentro

Ni el nombre del proyecto, ni la rama. Lo leen de `devflow.config.yml` con
`scripts/df-config.sh`. Sin eso, un template renombrado protege el nombre viejo — o sea, nada.

Y el nombre del proyecto tiene una precedencia declarada:
`$DEVFLOW_PROJECT_NAME` → `project.name` → el nombre de la carpeta.

---

## Lo que sigue siendo válido del blueprint, sin cambios

- El patrón de fases con compuertas y la razón de cada una.
- Los agentes, su contrato de salida y su sección de "lo que NO hace".
- La convención de evidencia (estado en el prefijo del nombre, carpeta plana, texto sobre imagen
  siempre que se pueda).
- Los locks atómicos con `noclobber`, y por qué la segunda escritura **tiene** que fallar.
- `reports/` gitignoreado por contrato.
- La tabla de worktree vs. rama, y cuándo usar cada uno.
- Que todo lo opcional viva en un archivo declarativo y no en prosa.
