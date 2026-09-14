# BACKLOG

Las historias con sus criterios de aceptación. Es lo que `/df-plan <ID>` lee cuando
`task_sources.default: backlog_file`.

**Vive en `docs/` y no en un documento externo a propósito: para que el diff exista.** Cuando una
decisión reescribe una historia, ese cambio se ve en el historial de git — y esa es justo la
información que se pierde cuando el backlog vive en un `.docx` que alguien va sobrescribiendo.

## Cómo se escribe una historia

El encabezado tiene que ser exactamente `### <ID> — <título>`: es lo que `/df-plan` busca para
resolver un ID, y toma desde ahí hasta el siguiente `###` o `##`.

```markdown
### TASK-01 — Título corto en una línea

**Como** <rol> **quiero** <qué> **para** <para qué>.

**Criterios de aceptación**
1. Dado <estado inicial>, cuando <acción>, entonces <resultado observable>.
2. ...

**Depende de:** <IDs, o "nada">
**Bloquea a:** <IDs, o "nada">
**Repo(s):** <nombre de la entrada en repos[]>
**Estimado:** <rango en horas — el rango del plan sale de aquí y después no cambia>

<!-- Recuadro de cambios: cuando una decisión reescribe esta historia, se anota aquí, con fecha
     y enlace a docs/DECISIONS.md. Que el cambio se vea sin leer el git log. -->
```

Sobre los criterios: **verificables o no sirven.** "Que se vea bien" no es un criterio; "el listado
carga en menos de 2s con 500 filas" sí. Si una historia llega sin criterios, `/df-plan` los deriva
y los marca `[propuesto por el agente — confirmar]` — pero confirmarlos es del dueño, no del
agente.

## Orden

Ordena por **dependencia técnica real**, no por componente ni por prioridad de negocio. Lo primero
en la lista debe ser lo que desbloquea a todo lo demás. Un backlog ordenado por presentación se ve
mejor y se construye peor.

---

<!-- Las historias van aquí abajo. -->
