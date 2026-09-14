# CODE_STANDARDS

Aquí van los documentos de estándares **largos y por stack** que no caben en una skill: la guía
exhaustiva de NestJS, la de Django, la de convenciones de un monorepo, la que trae versiones,
estructura completa y plantillas de código.

**Por qué separados de `.claude/skills/*-standards/`:** una skill se lee en cada tarea y tiene que
caber en el contexto — por eso es un Index de una línea por regla, con secciones que se abren solo
cuando aplican. Un documento de 800 líneas ahí adentro haría que el agente lo cargue completo o lo
ignore completo, y lo segundo es lo que pasa.

**Cómo se enlazan:** desde la sección profunda de la skill que corresponda, con una línea del tipo
*"Detalle completo: `docs/CODE_STANDARDS/<STACK>.md` §11"*. La skill dice **qué** hay que cumplir;
el documento dice **cómo se ve** en ese stack, con todo el detalle.

Esta carpeta empieza vacía a propósito. Un documento de estándares copiado de internet no lo
obedece nadie: el que sirve es el que alguien escribió mirando este código.
