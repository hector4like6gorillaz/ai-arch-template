# Claude Code Context — ai-arch-template (SIN INSTANCIAR)

> ## ⚠️ MODO PLANTILLA
>
> **Este workspace todavía no es un proyecto.** Es el template del que salen los proyectos.
>
> Si estás leyendo esto en una sesión y `devflow.config.yml` todavía tiene `{{MARCADORES}}`, lo
> primero y único que hay que hacer es:
>
> ```
> /df-setup
> ```
>
> **No planees, no construyas y no comitees nada de un proyecto real sobre esta carpeta sin haber
> corrido `/df-setup` antes.** Ese comando pregunta lo mínimo, llena la config, escribe el README
> y el `CLAUDE.md` del proyecto, prende los hooks y deja la raíz lista. También reemplaza este
> archivo por el del proyecto — así que este banner desaparece solo.
>
> Y antes de eso, comprueba a dónde apunta `git remote get-url origin`: si sigue apuntando al
> template, los commits del proyecto se van al template.

## Qué es esto mientras siga sin instanciar

La arquitectura **DevFlow** completa, lista para copiarse: agentes por rol, comandos de
plan/build/qa/review, un motor de 12 fases con compuertas, evidencia obligatoria, convención de
git con tres capas de refuerzo, y reportes de velocidad locales.

El manual completo está en `README.md`. El porqué de cada decisión, en
`devflow-maestro/archivo/ARQUITECTURA-DEVFLOW.md` (histórico: si discrepa con los archivos reales, mandan los archivos).

## Lo que NO hay que hacer sobre el template

| No | Por qué |
|---|---|
| Meterle código o docs de un proyecto real | Se contamina el template y el siguiente proyecto nace sucio |
| "Arreglar" un `{{MARCADOR}}` a mano y seguir | `/df-setup` hace eso **y** las otras siete cosas que faltan |
| Editar un agente o un comando para desactivar algo | Todo lo opcional se apaga en `devflow.config.yml` |
| Borrar `devflow-maestro/` por "no ser del proyecto" | Es de dónde salió esto y cómo se mejora |

## Si lo que quieres es mejorar el template mismo

Eso sí va aquí, y es bienvenido — pero como cambio del template, no de un proyecto:

- Una regla que se aprendió trabajando: va a la skill o al documento de `workflow/` que
  corresponda, **con el caso que la motivó escrito**. Una regla sin cicatriz no se obedece.
- Un stack nuevo: `templates/STACK-SKILL-PLANTILLA.md` es el molde.
- Y anótalo en `devflow-maestro/CHANGELOG-TEMPLATE.md`, para que los proyectos ya instanciados
  sepan qué se les puede traer.
