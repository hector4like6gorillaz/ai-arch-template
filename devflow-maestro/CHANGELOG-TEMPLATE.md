# Changelog del template

Cambios del **template**, no de ningún proyecto. Un proyecto ya instanciado mira esta lista para
decidir qué traerse — nada se propaga solo.

Formato de cada entrada: qué cambió, **el caso que lo motivó**, y si un proyecto viejo necesita
hacer algo. Sin el caso, la entrada no sirve: dentro de seis meses nadie va a saber si esa regla
resolvía algo o era una idea de una tarde.

---

## 1.1.0 — 2026-12-12

Puesta al día con Claude Code a diciembre de 2026. **El caso:** al revisar el template contra la
documentación vigente, varias piezas resolvían a mano cosas que Claude Code ya trae, y dos no
funcionaban como parecían.

- **`.claude/commands/` → `.claude/skills/df-*/SKILL.md`.** Claude Code fusionó comandos y skills.
  Se siguen invocando igual (`/df-plan`, `/df-build`…), y Claude los
  sigue disparando solo cuando le pides algo en lenguaje natural ("revisa este PR" → `df-review`)
  según su `description` — por eso **no** llevan `disable-model-invocation`. `df-status` y `df-report` corren en `haiku`.
  Cada `description` termina con «Úsalo cuando…» y frases de ejemplo, para que Claude acierte qué
  `df-*` correr cuando se le habla en lenguaje natural.
- **Stacks:** `.claude/skills/stacks/<stack>.md` no se detectaba como skill (Claude Code solo
  reconoce `<nombre>/SKILL.md`). Ahora es `.claude/skills/stack-<stack>/SKILL.md`. El molde pasó
  a `templates/STACK-SKILL-PLANTILLA.md` para que no se cargue como skill.
- **Agentes:** `tools:` no acepta patrones como `Bash(git diff *)`; se cambió a `Bash` con el
  límite escrito en el agente. `qa-tester`, `tech-planner` y `pr-reviewer` precargan su skill
  (`skills:`). `frontend-dev` y `qa-tester` reciben las tools de Claude in Chrome para las capturas
  de las Fases 3 y 7 (antes no las tenían disponibles como subagentes).
- **Firma:** `settings.json` trae `attribution: { commit: "", pr: "" }`. `guard-firma.sh` se queda
  como red de seguridad.
- **Permisos:** se niegan también `git push -f` y `--force-with-lease`; `npm install`/`npx` piden
  confirmación (cadena de suministro).
- **`df-security`:** menciona `/security-review` nativo como segunda opinión.
- **Blueprint:** `ARQUITECTURA-DEVFLOW.md` pasó a `devflow-maestro/archivo/` — era una copia
  desactualizada de agentes y comandos y confundía al agente si lo leía.

**Qué hacer si vienes de 1.0.0:** mueve tus `stacks/*.md` propios a `stack-<nombre>/SKILL.md`,
borra `.claude/commands/` después de copiar `.claude/skills/df-*`, y agrega `attribution` a tu
`settings.json`.

---

## 1.0.0

Primera versión. Reproduce la arquitectura DevFlow de su primera instancia real, quitándole todo
lo del cliente y sumando lo que esa instancia aprendió corriendo meses en producción.

**Incluye:** 10 agentes · 13 comandos `/df-*` · motor de 12 fases con 5 compuertas · 3 skills de
standards + 8 plantillas de stack + molde para agregar más · 4 capas de protección de la rama
principal · reportes de velocity y rework locales · `/df-setup` para instanciarlo.

**Diferencias contra el blueprint original:** ver `DELTA-vs-BLUEPRINT.md` — nueve puntos, cada uno
con el caso que lo motivó.

**Qué hacer si vienes de una instancia anterior:** nada automático. Lee el delta y trae lo que te
sirva, empezando por las fases 7.9 y 11, que son las que más se notan.
