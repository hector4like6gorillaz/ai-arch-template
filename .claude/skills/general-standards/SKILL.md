---
name: general-standards
description: Reglas de código para repos que no son ni backend ni frontend — infraestructura,
  datos/ETL, librerías, CLIs, automatizaciones. Lee el Index; abre una sección profunda solo
  cuando aplica.
---

## Para qué existe esta skill

Los `kind` `infra`, `data` y `other` no tienen un agente ni unas reglas propias en la mayoría de
los workspaces, y ahí es donde se cuela el trabajo sin compuertas: *"es solo un script"*, *"es
solo un pipeline"*, *"es solo Terraform"*. Un `terraform apply` mal hecho borra más rápido que
cualquier endpoint.

**Lo que cambia para estos repos es CÓMO se verifica, nunca SI se verifica.** La Fase 7 sigue
exigiendo la superficie real; lo que esa superficie es lo declara `repos[].verify_surface` en
`devflow.config.yml`, en una línea, antes de empezar.

## Principio de gobierno
El mismo de las otras dos: el código nuevo cumple; el existente mejora solo donde la tarea lo
toca; la deuda de más allá va a `docs/TECH-DEBT-<dev>.md`, nunca al repo de producto.

## Cómo leer estas reglas — importante

**Esto es la FORMA, no la ley de ningún lenguaje.** Cada no-negociable es un principio; cómo se
cumple depende del stack, y el stack lo decide el repo, no este archivo.

- Los ejemplos de código están en un lenguaje concreto porque hay que escribirlos en alguno. **La
  regla es el principio, no la sintaxis.** "Vacío no es cero" vale igual en Python, Go, C# o PHP —
  lo que cambia es cómo se escribe.
- Si tu stack resuelve un principio con otro mecanismo, ese mecanismo **es** el cumplimiento. Un
  DTO con `class-validator`, un modelo Pydantic, un `serializers.Serializer` de Django, un
  `FormRequest` de Laravel o un struct con tags de validación en Go son la misma regla.
- Si un principio **no aplica** a tu stack, se dice en el `CODING-STANDARDS-<KIND>-<repo>.md` que
  escribe `/df-init`, con la razón. No se borra de aquí, y tampoco se finge que se cumple.
- Lo propio del framework va en `.claude/skills/stack-<stack>/SKILL.md`; lo propio de tu repo, en el
  `CODING-STANDARDS-*` que `/df-init` genera citando `archivo:línea` reales. **Una regla sin
  cicatriz local no se obedece** — por eso las genéricas viven aquí y las que muerden se generan
  allá.

## Index

### No-negociables

| # | Regla, en una línea | Por qué existe |
|---|---|---|
| [N1](#n1-ninguna-prueba-consagra-el-defecto) | Ninguna prueba consagra el defecto | Igual que en los otros dos |
| [N2](#n2-verde-no-es-hecho) | Verde no es *hecho* — se verifica en la superficie declarada (Fase 7) | Un plan de Terraform que compila no es un `apply` que quedó bien |
| [N3](#n3-nunca-fallar-en-silencio) | Nunca fallar en silencio — todo script sale con código distinto de cero cuando falla | Un job que "termina bien" habiendo fallado a la mitad es peor que uno que truena |
| [N4](#n4-idempotencia-declarada) | Correrlo dos veces hace lo mismo que correrlo una — o dice por qué no | Lo que no es idempotente se corre una vez y nadie se atreve a repetirlo |
| [N5](#n5-el-cambio-destructivo-se-anuncia-y-se-confirma) | Todo borrado o reemplazo se muestra antes y se confirma | Un `apply` que se lleva un volumen no tiene deshacer |
| [N6](#n6-ningún-secreto-en-el-repo-ni-en-la-evidencia) | Ningún secreto en el repo, ni en la evidencia | Esto no es exclusivo de infra, pero es donde más pasa |

### Secciones profundas

| Sección | Resumen | Ábrela cuando… |
|---|---|---|
| [Infraestructura como código](#infraestructura-como-código) | El `plan` es la evidencia; el estado remoto tiene un solo escritor | Tocas Terraform, CloudFormation, Pulumi, k8s |
| [Datos y pipelines](#datos-y-pipelines) | Reproducible desde la fuente, con conteos antes y después | Tocas un ETL, una migración de datos, un job programado |
| [CLIs y automatizaciones](#clis-y-automatizaciones) | Salida legible, códigos de salida honestos, `--dry-run` donde destruya | Escribes o cambias un script que otros van a correr |
| [Librerías](#librerías) | La API pública es un contrato; romperla es un `BREAKING CHANGE` | Cambias algo exportado |
| [Convenciones del repo](#convenciones-del-repo) | Estructura y nombres ya presentes | Creas un archivo nuevo |

## No-negociables

### N1. Ninguna prueba consagra el defecto
Si el repo tiene pruebas, aplica igual: un test que falla sin el fix, verificado con `stash`. Si
**no** las tiene, la Fase 6 no se declara verde por ausencia — se dice *"este repo no tiene suite;
la verificación es la de la Fase 7"* y se sigue. Nunca se marca una compuerta cumplida por vacío.

### N2. Verde no es *hecho*
`terraform validate` en verde, `dbt compile` sin errores o un script que "corre" no son la
verificación: son el paso previo. La Fase 7 ejecuta lo que declara `verify_surface` y guarda su
salida como evidencia diffeable (`after-*.txt`).

### N3. Nunca fallar en silencio
```bash
# NO — el script "termina bien" aunque el paso de en medio truene
set -u
hacer_algo
seguir_como_si_nada

# SÍ
set -euo pipefail
hacer_algo || { echo "falló hacer_algo" >&2; exit 1; }
```
En un pipeline de datos, lo mismo: una fila que no se pudo procesar se cuenta y se reporta; no se
descarta callando.

### N4. Idempotencia declarada
Correr el script/pipeline/apply dos veces seguidas deja el mismo estado que correrlo una. Si por
la naturaleza del cambio **no** puede ser idempotente (una migración de datos destructiva, por
ejemplo), se dice en el plan, se protege con una comprobación de "ya se corrió", y esa
comprobación se prueba.

### N5. El cambio destructivo se anuncia y se confirma
Todo lo que borre, reemplace o recree un recurso con estado se muestra **antes** (el `plan`, el
`--dry-run`, el `SELECT count(*)` de lo que se va a tocar) y se confirma explícitamente. La
autorización de la Fase 8 no cubre esto: es una confirmación aparte, en la Fase 4, antes de tocar
nada.

### N6. Ningún secreto en el repo ni en la evidencia
Los valores van al gestor de secretos o a un `.env` gitignoreado; el repo trae `.env.example` con
las claves y sin los valores. Y la evidencia se revisa antes de commitear: la salida de un `apply`
o de una consulta trae credenciales con más frecuencia de la que uno esperaría.

## Infraestructura como código
El `plan` (o su equivalente) es la evidencia `before`, y la salida del `apply` es el `after` —
las dos en `.txt`, que diffea. El estado remoto tiene **un solo escritor**: dos tareas aplicando
en paralelo sobre el mismo backend es el caso peor de `surfaces`, porque mergean limpio en git y
se pisan en el servidor. Decláralo en `schema_owners`.

## Datos y pipelines
Todo cambio se mide: conteos, sumas de control o un muestreo de filas, **antes y después**, en la
evidencia. Un pipeline es reproducible desde la fuente — si para volver al estado anterior hace
falta un respaldo, ese respaldo se toma antes y se dice dónde quedó.

## CLIs y automatizaciones
Salida legible para quien no escribió el script; código de salida honesto; `--dry-run` en todo lo
que destruya, y que el `--dry-run` sea el default cuando el riesgo lo amerite. Un script que otros
van a correr trae en su encabezado qué hace, qué necesita y qué deja.

## Librerías
Lo exportado es un contrato. Cambiar una firma, un default o el tipo de un retorno es un
`BREAKING CHANGE:` en el commit, y dispara un bump `major` (ver `workflow/GIT-CONVENTIONS.md` §
Versionado semántico). Lo interno se mueve libre; lo exportado, nunca en silencio.

## Convenciones del repo
Un archivo nuevo se nombra y ubica como sus vecinos. Si el repo no tiene convención todavía
porque está naciendo, se establece una en el plan y se escribe aquí — no se deja "para después".
