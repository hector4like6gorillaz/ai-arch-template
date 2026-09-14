# Evidence Spec

## Estructura

```
docs/tasks/<TASK-ID>/evidence/
```

Plana, sin subcarpetas `before/` y `after/` — **el estado va en el prefijo del nombre del
archivo, no en la ruta**, para que el par before/after de una misma pantalla u endpoint se lea
uno al lado del otro con un simple `ls` ordenado alfabéticamente.

## Convención de nombres

```
<estado>-<superficie>[-<pasada>][-NN][-slug].<ext>
```

- `estado` ∈ `before | after`
- `superficie` ∈ `api | web | android | ios | db`
- `pasada` — **opcional**, ver § La pasada, más abajo
- `NN` — secuencia de dos dígitos, solo si hay más de una captura de la misma superficie/estado
- `slug` — corto, en español, describe qué se ve

Ejemplos:
```
before-api-crear-orden.txt
after-api-crear-orden.txt
before-web-01-checkout.png
after-web-01-checkout.png
before-android-login.png
after-android-login.png
```

## La pasada

Una tarea real produce evidencia en **varias rondas**: el build, la pasada de QA, los arreglos que
salen de ella, y a veces un segundo QA. Todas son `after` de la misma superficie, así que sin un
distintivo se pisan entre sí.

**El distintivo va después de la superficie, nunca al principio.** El estado sigue siendo lo
primero que se lee, y por eso el par `before`/`after` de un mismo endpoint se sigue leyendo junto
con un `ls` ordenado — que es la razón de ser de toda esta convención.

| Ronda | Cómo se llama | Ejemplo |
|---|---|---|
| Build | **sin distintivo** | `after-api-01-flujo-completo.txt` |
| QA independiente | `qa` + el número del criterio | `after-api-qa20-rechazos-del-escaneo.txt` |
| Arreglos de un bug reportado | `fix` + el número del bug | `after-api-fix1-el-folio-ya-no-miente.txt` |
| Segunda vuelta de cualquiera | el mismo distintivo con `2` | `after-api-qa2-...`, `after-api-fix2-...` |

**Lo que NO se hace, y por qué está escrito aquí:**

- **Ni una subcarpeta.** `evidence/qa/` deja las evidencias de QA fuera del `ls` que ordena todo lo
  demás, y rompe justo lo que la carpeta plana busca.
- **Ni el distintivo al principio.** `qa-after-api-...` manda el estado al segundo lugar y desordena
  los pares `before`/`after`.

> **De dónde salió esta sección.** En el proyecto donde nació esta arquitectura la convención
> original no contemplaba las rondas, y la primera tarea que tuvo cuatro improvisó: creó una
> subcarpeta `qa/` y nombres que empezaban con `qa-`/`fix-`. No fue descuido — fue un hueco real
> de la convención. Se dejó tal cual, como testimonio, y la regla se escribió para las siguientes.
> **Si te pasa lo mismo, no renombres 30 archivos ya commiteados**: arregla la convención y aplica
> de la tarea siguiente en adelante.

## Por qué backend es texto, no imagen

`.txt`/`.http` con el request y el response completos (headers relevantes, status, body) **se lee
igual de bien que un PNG dentro de un PR y además diffea** — un PNG no. Es una decisión, no una
excepción: siempre que la superficie lo permita (API, CLI, logs), el formato diffeable gana.

## Prohibición dura

Ninguna evidencia contiene una contraseña, token, o valor de `.env` real — **ni siquiera dentro de
una captura de pantalla**. Si una credencial aparece por accidente en una evidencia ya generada,
se borra y se regenera antes de que la tarea avance a la Fase 8.

## Lenguaje

Un reporte que hay que traducir no cumplió su función. Quien lo lee es un dev que conoce su stack
pero no tiene por qué cargar el vocabulario académico: **si un término de teoría de grafos, de
seguridad o de testing tiene un equivalente cotidiano, se usa el cotidiano.** Si el término
técnico es imprescindible, se define la primera vez, en la misma línea — no en un glosario aparte.

Ejemplos reales de términos que se colaron en reportes, con lo que había que decir en su lugar.
**Agrega los tuyos**: la lista sirve cuando crece con lo que de verdad confunde a quien lee aquí.

| En vez de | Escribe |
|---|---|
| vector | otra forma de provocar el mismo problema |
| arista | una transición de un estado a otro (`2 → 3`) |
| sondear / sondeo | mandar peticiones a propósito para ver qué contesta |
| oráculo | que la API conteste algo que quien pregunta no debería poder saber |
| marcador de presencia | en el log se anota si hubo motivo o no, pero no el texto |
| carve-out | una excepción dentro de la regla |
| radio de impacto | qué más se pudo romper al tocar esto |

**Excepción:** el vocabulario que ya usa el `plan.md` de la tarea se respeta —si el plan la llamó
"matriz de transiciones", eso seguirá siendo mientras dure la tarea—, porque dos nombres para lo
mismo cuesta más que un término de más. Pero la primera vez que aparece en un reporte se dice qué es.

Esto no es estilo: un hallazgo que el dueño tiene que preguntar qué significa no le sirve todavía
para decidir, y esa ronda de ida y vuelta es exactamente lo que el reporte existía para evitar.

## Plantillas

### `qa-report.md`
```markdown
# QA — <TASK-ID>

| # | Criterio | Resultado | Evidencia |
|---|---|---|---|
| 1 | <criterio> | PASA / FALLA | <ruta> |

## Casos límite probados
<...>

## Regresión
<...>
```

### `bug-report.md`
```markdown
# Bug <n> — <TASK-ID>

**Criterio afectado:** <...>
**Pasos para reproducir:** <numerados>
**Esperado:** <...>
**Observado:** <...>
**Evidencia:** <ruta>
**Severidad:** alta | media | baja
```

### `REPRO.md` — cuando alguien reproduce para otra persona (ej. la pierna de una plataforma que
solo un dev puede correr)
```markdown
# REPRO — <TASK-ID>

1. Pasos exactos, numerados, ejecutables por alguien que no vio el bug.
2. Cuenta y datos usados (nunca la credencial en texto).
3. Qué se ve vs. qué se esperaba — captura o video al lado. El video no es opcional si el
   síntoma es temporal (aparece y desaparece).
4. LO QUE DE VERDAD IMPORTA — causa raíz confirmada con archivo:línea.
5. Qué no se pudo determinar, y qué haría falta para determinarlo.
6. Cambios de alcance o estimado descubiertos en el camino — aparte, al final, nunca mezclados
   con la causa raíz.
```
