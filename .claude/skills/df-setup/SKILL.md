---
name: df-setup
description: >-
  Instancia este template como un workspace de verdad — pregunta lo mínimo, llena
  devflow.config.yml, escribe el README y el CLAUDE.md del proyecto, prende los hooks y deja la
  raíz lista para clonar repos. Se corre UNA vez, al abrir el template por primera vez. Úsalo
  cuando pidan configurar, instanciar o arrancar este template por primera vez («arma el
  proyecto», «configura el workspace»).
argument-hint: "[nada — pregunta lo que necesita]"
allowed-tools: Read, Grep, Glob, Write, Edit, Bash(git *), Bash(gh *), Bash(bash scripts/*), Bash(ls *), Bash(cat *), Bash(mv *), Bash(cp *), Bash(mkdir *), Bash(date *), AskUserQuestion
---

## Cuándo corre, y cuándo NO

Corre cuando `devflow.config.yml` todavía tiene `{{MARCADORES}}`. Si ya no los tiene, **te
detienes y lo dices**: este workspace ya está instanciado, y volver a correr esto pisaría
decisiones que alguien ya tomó. Para agregar un repo nuevo el comando es `/df-init`, no este.

## Antes de preguntar nada: el remoto

```bash
git remote get-url origin 2>/dev/null
```

Si el remoto **apunta al repo del template**, dilo primero y con claridad:

> Este clon todavía apunta al template. Si comiteas aquí, los cambios de tu proyecto van al
> template. Cámbialo antes de seguir:
> `git remote set-url origin <url-del-repo-nuevo>` — o `git remote remove origin` si todavía no
> existe el repo.

No sigas hasta que esté resuelto o el dueño diga explícitamente que va a trabajar sin remoto por
ahora. Es el único error de este comando que no tiene arreglo barato: se descubre cuando ya hay
diez commits del proyecto en el historial del template.

## Lo que preguntas — todo junto, no de uno en uno

Usa `AskUserQuestion` agrupando; nadie quiere ocho preguntas seguidas. Y **propón un default
razonable en cada una**, derivado de lo que ya puedes ver:

| Qué | De dónde sale el default que propones |
|---|---|
| Nombre del proyecto | El nombre de la carpeta, en mayúsculas legibles |
| `slug` corto | El nombre de la carpeta, sin el prefijo `ai-arch-` |
| Tu nombre de git | `git config user.name` — **muéstralo tal cual**, es lo que la tabla `team` tiene que decir exactamente |
| ¿Alguien más en el equipo? | No. Una fila es el caso normal, no un modo degradado |
| Rama principal de los repos de producto | `main` |
| Rama protegida de ESTE repo | `main` |
| Idioma del producto vs. de los comentarios | Pregúntalo: es el N7 de las standards y sin decidirlo cada archivo elige distinto |
| De dónde entran las tareas | `paste` si no hay backlog todavía; `backlog_file` si el dueño ya tiene uno |
| Qué repos vas a clonar dentro | Pregunta nombre, URL y `kind` de cada uno. Cero repos es una respuesta válida — se agregan después con `/df-init` |

Sobre `kind`: los valores son `backend`, `frontend`, `mobile`, `infra`, `data` y `other`, y lo que
deciden es **qué agente implementa y qué forma tiene la evidencia obligatoria** (la tabla está en
`devflow.config.yml`, encima de `repos:`). Si el repo es `other`, pregunta también su
`verify_surface`: en una línea, qué se ejecuta de verdad para comprobar que un cambio quedó. Sin
eso, ese repo se queda sin Fase 7 y es justo el agujero que este workspace existe para tapar.

## Lo que escribes, en orden

1. **`devflow.config.yml`** — reemplaza cada `{{MARCADOR}}` con lo que te dijeron. No dejes
   ninguno: al final, `grep -n '{{' devflow.config.yml` no debe devolver nada.
2. **`CLAUDE.md`** — desde `templates/CLAUDE-PROYECTO.md`, con el nombre, el equipo y la tabla de
   estructura llenos. Borra el banner de MODO PLANTILLA.
3. **`README.md`** — desde `templates/README-PROYECTO.md`. El README que estás reemplazando es el
   manual del template: **muévelo, no lo borres** →
   `mv README.md devflow-maestro/COMO-USAR-EL-TEMPLATE.md` antes de escribir el nuevo. Se va a
   necesitar el día que alguien quiera entender por qué el workspace es como es.
4. **El N7 de las standards** — llena la tabla de idioma en
   `.claude/skills/backend-standards/SKILL.md` y `frontend-standards/SKILL.md` con lo que se
   decidió, y **borra el aviso de "sin instanciar"** de las dos. Que las dos digan lo mismo no es
   opcional: dos mitades del mismo producto en idiomas distintos es un defecto que ve el usuario.
5. **`docs/DECISIONS.md`** — su primera entrada es este setup: qué se decidió y por qué, con fecha.
   Es la decisión más vieja del proyecto y merece estar escrita.

## Lo que ejecutas

```bash
bash scripts/bootstrap.sh          # crea reports/ desde templates/, prende hooks, verifica .gitignore
```

Después, por cada repo que te hayan dado:

```bash
git clone <url> ./<nombre>
```

y agrega **dos** líneas por repo: una en `.gitignore` (`<nombre>/` y `<nombre>-*/` para los
worktrees) y una entrada en `repos[]` de `devflow.config.yml`.

## La verificación, antes de cantar victoria

No reportes "listo" sin correr esto y mostrar su salida:

```bash
grep -rn '{{' devflow.config.yml CLAUDE.md README.md || echo "sin marcadores pendientes"
git check-ignore -v reports/velocity/    # tiene que responder: reports/ está ignorado
git config core.hooksPath                # tiene que decir .githooks
ls .locks/ docs/tasks/ reports/velocity/
```

Si `git check-ignore` no responde, `reports/` **no** está ignorado y la velocidad de la gente se
va a sincronizar a un repo compartido. Arréglalo antes de seguir; es el paso que más se salta.

## El commit

**Orden importa, y `bootstrap.sh` ya lo respeta:** si el repo no tenía historial, él hace el commit
de scaffold **antes** de prender los hooks. La razón es que `git init` deja `HEAD` apuntando a una
rama que todavía no existe — con los hooks ya prendidos, ese primer commit se niega (correcto) pero
la rama base nunca nace, y el primer PR se queda sin destino.

Así que para cuando llegas aquí, `main` ya existe y los hooks ya están activos. Tu commit de setup
va en una rama, como todos los demás:

```bash
git checkout -b chore/setup-workspace
git add -A
git commit -m "chore: instanciar workspace devflow para <proyecto>"
git push -u origin chore/setup-workspace
gh pr create --base main --fill
```

Que el primer PR del repo sea el del setup es la mejor forma de comprobar, el día uno, que las
capas quedaron bien puestas.

## Cómo cierras

Con el siguiente paso escrito, no con un "ya quedó":

- Si hay repos clonados: `/df-init` para que detecte su stack y escriba sus standards con
  ejemplos reales de esos repos.
- Si no hay ninguno todavía: dile cómo agregar el primero (README § Agregar un repo).
- Y en las dos: el ritmo de una tarea empieza en `/df-plan`.

## Lo que NO hace

- No inventa un nombre de proyecto, un equipo o un repo que nadie mencionó.
- No decide el idioma del producto por su cuenta — es una decisión del dueño, y queda escrita.
- No clona un repo cuya URL no le dieron.
- No corre `/df-init` por su cuenta: lo ofrece. `/df-init` lee repos reales y tarda; que arranque
  solo, sin que nadie lo esté viendo, no ayuda.
- No borra el manual del template — lo mueve a `devflow-maestro/`.
