---
name: stack-<stack>
description: Molde para agregar un stack que este template todavía no trae. Cópialo como
  `.claude/skills/stack-<stack>/SKILL.md`, llénalo, y pon `<stack>` en `repos[].stack`.
---

> **Esto es un molde, no una skill activa.** Vive en `templates/` y no en `.claude/skills/`
> para que Claude no lo cargue como una skill real. Cópialo, no lo edites.
>
> Los stacks que el template ya trae: `node-nest`, `react-next`, `react-native`, `vue`, `dotnet`,
> `java-spring`, `python-fastapi`, `go`. Si el tuyo no está —Rails, Laravel, Flutter, Swift,
> Kotlin, Elixir, Rust, Astro, Svelte, Django, Terraform…— este es el molde y toma diez minutos.

## Cómo se llena, y qué NO va aquí

Tres o cuatro reglas por sección, no un manual del framework. Lo que va aquí es **lo que un dev
competente en otro stack haría mal en este** — no lo que la documentación oficial ya explica.

Y lo específico de *tu repo* tampoco va aquí: eso lo escribe `/df-init` en
`CODING-STANDARDS-<KIND>-<repo>.md`, citando `archivo:línea` reales. Este archivo es del
framework; aquel es del proyecto.

## No-negociables propios del stack

- <la regla que este framework impone y que otro no — validación, inyección, ciclo de vida>
- <la que si se rompe no falla en voz alta>
- <cómo se generan las migraciones/artefactos aquí, si aplica>

## Comandos

- Test: `<comando>`
- Lint / typecheck: `<comando>`
- Dev server: `<comando>` (y en qué puerto por default — va también a `repos[].port`)
- Migración / build / deploy local: `<comando>`, si aplica

## Trampas conocidas

- <el bug clásico del framework: el que se diagnostica como bug de negocio y es del ciclo de vida>
- <lo que cambia de comportamiento al subir de versión mayor sin que el código cambie>
- <el default que sorprende: alcance de una instancia, caché, orden de ejecución>

## Cuándo NO usar este stack para una tarea

<opcional — si hay un tipo de cambio que en este stack conviene hacer de otra forma, dilo aquí>
