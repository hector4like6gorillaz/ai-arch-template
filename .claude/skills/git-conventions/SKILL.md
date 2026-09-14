---
name: git-conventions
description: Convención de ramas, commits y PRs — resumen; el detalle completo vive en
  workflow/GIT-CONVENTIONS.md.
---

Ver `workflow/GIT-CONVENTIONS.md` para el documento completo. Resumen operativo:

- **Las ramas protegidas del repo de workflow no aceptan commits directos, de nadie.** Todo entra
  mergeando un PR — `devflow.config.yml` → `workspace_repo.git.allow_direct_commits: false`. Lo
  hacen cumplir los hooks de `.githooks/` (se prenden con `scripts/install-hooks.sh`), la
  compuerta `.claude/hooks/guard-main.sh` del lado del agente, y el ruleset de GitHub. Ver
  `workflow/GIT-CONVENTIONS.md` § El repo de workflow va por PR.

- **Un repo de producto puede tener su propia rama base.** Antes de crear una rama o abrir un PR,
  revisa si esa entrada de `repos[]` trae su propio bloque `git:`; si no, aplica el global.

- Rama: `<type>/<TASK-ID>-<slug>` desde `git.main_branch` (o `hotfix_base` si `type: hotfix`).
- Commit: `type(TASK-ID): asunto en imperativo` + cuerpo (causa raíz, fix, qué aserción cambió) +
  footer opcional `BREAKING CHANGE:` / `Refs:`. **Sin trailer de coautoría ni firma de
  herramienta**, ni en el commit ni en el PR ni en sus comentarios.
- PR: plantilla con criterios de aceptación como checklist, evidencia enlazada, superficies
  tocadas, qué no se pudo verificar. El título va como `<TASK-ID> — <título>`.
- Un PR sin segundo revisor configurado (`require_second_reviewer: false`, o un solo dev en
  `team`) se mergea uno mismo, el mismo minuto — esperar una aprobación que nadie debe es el
  error, no la prudencia.
- El papeleo de una tarea se acumula en su rama y sale en **un solo PR, en la Fase 8**.
- Después del merge: borrar rama y worktree (Fase 11). No es opcional — `/df-status` cuenta una
  rama mergeada viva como trabajo en curso, y decide mal el paralelismo.
- Versionado semántico opcional por repo (`/df-version`) — el mapeo commit → bump está en
  `workflow/GIT-CONVENTIONS.md` § Versionado semántico, y es la fuente canónica.
