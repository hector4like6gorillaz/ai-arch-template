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
