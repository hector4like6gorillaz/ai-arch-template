---
name: backend-standards
description: Reglas de código para el lado servidor de este proyecto (API, servicio, CLI, worker).
  Lee el Index; abre una sección profunda solo cuando aplica, con offset+limit.
---

## Principio de gobierno

El código nuevo cumple el estándar. El código existente se mejora solo donde la tarea ya lo toca.
Si cumplirlo de verdad exige un refactor más allá del alcance de la tarea, se hace lo mejor
posible dentro del footprint y se registra en `docs/TECH-DEBT-<dev>.md` — nunca en el repo de
producto, ni en el PR, ni en un comentario de código: en un proyecto para un cliente, ese texto
ahí se vuelve su argumento para cobrarnos un refactor que nadie pidió.

## Cómo usar este archivo

Lee solo este Index. Cada fila resume la regla en una línea — normalmente basta. Abre una sección
profunda solo cuando su columna "ábrela cuando…" aplica a lo que estás escribiendo, y ábrela con
`offset`+`limit`, no el archivo entero. El subagente de conformidad (Fase 5) relee las secciones
por su cuenta — no necesitas precargarlas para esa revisión.

**Este documento es agnóstico de stack a propósito.** Lo propio de un framework vive en dos
lugares distintos: `.claude/skills/stack-<stack>/SKILL.md` (las trampas conocidas del framework) y
`CODING-STANDARDS-BACKEND-<repo>.md` en esta misma carpeta, que **escribe `/df-init` leyendo el
repo real** y donde cada regla cita `archivo:línea` de ese proyecto. Una regla sin cicatriz local
no se obedece; por eso las genéricas viven aquí y las que muerden se generan allá.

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

### No-negociables — siempre en efecto

| # | Regla, en una línea | Por qué existe |
|---|---|---|
| [N1](#n1-ninguna-prueba-consagra-el-defecto) | Ninguna prueba consagra el defecto — se arregla, no se rodea | Una prueba que fija el bug como "esperado" es la forma más barata de nunca arreglarlo |
| [N2](#n2-verde-en-unitarias-no-es-hecho) | Verde en unitarias no es *hecho* — se verifica en la superficie real (Fase 7) | El código puede pasar la suite y seguir sin resolver el síntoma que reportó el cliente |
| [N3](#n3-sin-kill-switches-hardcodeados) | Sin kill-switches hardcodeados de comportamiento | Un `if (false)` deshabilitando lógica es indistinguible de un bug hasta que alguien lo grep-ea |
| [N4](#n4-un-revert-registra-qué-arreglaba) | Un revert registra qué arreglaba y limpia lo que dejó | Un revert silencioso reintroduce el defecto original sin que nadie sepa que volvió |
| [N5](#n5-vacío-no-es-cero) | Vacío no es cero — nunca `Number(x) \|\| 0` sobre input de usuario | `0` puede ser un id o cantidad válida; `\|\| 0` la confunde con ausencia |
| [N6](#n6-nunca-fallar-en-silencio) | Nunca fallar en silencio — toda ruta de error surfacea un mensaje | Una excepción tragada es indistinguible de "funcionó" hasta que el dato corrupto aparece río abajo |
| [N7](#n7-idioma--decisión-del-proyecto) | Idioma: **[definir en el setup]** — qué va en inglés y qué en español | Sin la regla escrita, cada archivo elige distinto y el catálogo de mensajes queda impagable |

### Secciones profundas — abre solo la que aplica

| Sección | Resumen en una línea | Ábrela cuando… |
|---|---|---|
| [Autenticación y autorización](#autenticación-y-autorización) | El permiso se valida server-side, nunca confiando en un campo del cliente | Tocas un endpoint que expone o modifica un recurso con dueño |
| [Validación de entrada](#validación-de-entrada) | Se valida en el borde, con tipos, no con `if` sueltos repetidos | Agregas o cambias un parámetro/body de entrada |
| [Persistencia y transacciones](#persistencia-y-transacciones) | Escritura multi-paso es transaccional; un solo escritor por esquema | Tocas más de una tabla/colección en una operación |
| [Migraciones](#migraciones) | Append-only, reversibles, un dueño por esquema | Agregas o cambias una migración |
| [Async y colas](#async-y-colas) | Reintentos idempotentes, dead-letter explícito | El endpoint dispara trabajo en segundo plano |
| [Manejo de errores](#manejo-de-errores) | Códigos consistentes, cuerpo de error estructurado | Cambias una ruta de error o agregas un endpoint |
| [Logging](#logging) | Nunca loguear un secreto o dato sensible completo | Agregas un log en una ruta que toca datos de usuario |
| [Contratos de API](#contratos-de-api) | El contrato de entrada/salida es explícito y versionado, no un objeto anónimo | Agregas o cambias un endpoint con body/response |
| [Testing](#testing) | Test que falla sin el fix, sin mocks sobre la costura del bug | Escribes o cambias un test |
| [Convenciones del repo](#convenciones-del-repo) | Estructura de carpetas y nombres ya existentes en el repo | Creas un archivo nuevo |

## No-negociables

### N1. Ninguna prueba consagra el defecto
Verifica apartando el fix (`stash`) que el test falla; regrésalo y confirma que pasa.
```ts
// NO — el test fija el comportamiento roto como "correcto"
expect(getDiscount(0)).toBe(null); // 0 debería ser un descuento válido

// SÍ — el test exige el comportamiento correcto
expect(getDiscount(0)).toBe(0);
```

### N2. Verde en unitarias no es *hecho*
La Fase 7 exige consumir la superficie real. Una suite verde con el endpoint todavía roto en
producción es el escenario exacto que este no-negociable previene.

### N3. Sin kill-switches hardcodeados
```ts
// NO
if (false) { await sendNotification(user); }

// SÍ — un flag real, con su dueño y su fecha de retiro documentados en config
if (features.notifications.enabled) { await sendNotification(user); }
```

### N4. Un revert registra qué arreglaba
El commit del revert dice qué defecto reintroduce revertir, y limpia migraciones/flags que ese
cambio dejó a medias — un revert que no lo dice dificulta saber por qué volvió el bug original.

### N5. Vacío no es cero
```ts
// NO — un id de catálogo 0 se trata como ausente
const categoryId = Number(input.categoryId) || 0;

// SÍ — la ausencia se representa como ausencia
const categoryId = input.categoryId != null ? Number(input.categoryId) : null;
```

### N6. Nunca fallar en silencio
```ts
// NO
try { await charge(order); } catch { /* nada */ }

// SÍ
try { await charge(order); } catch (err) {
  logger.error('charge failed', { orderId: order.id, err });
  throw new PaymentFailedError(order.id, err);
}
```

### N7. Idioma — decisión del proyecto

> ⚠️ **Sin instanciar.** Llena esta tabla en el setup y borra este aviso. Una regla de idioma sin
> decidir no es "flexible": es cada archivo eligiendo distinto, y un catálogo de mensajes que
> después nadie puede internacionalizar sin reescribirlo.

| Qué | Idioma |
|---|---|
| Mensajes de error que ve el usuario, documentación de API pública | **[definir]** |
| Código: clases, métodos, variables, claves, DTOs, tablas y columnas | **[definir]** |
| Comentarios inline y docstrings | **[definir]** |
| Plan, `DECISIONS.md`, evidencia, reportes | **[definir]** (coordinación humana) |

Regla práctica que suele funcionar: *si lo ve el cliente, va en el idioma del cliente; si lo lee
el equipo para revisar, va en el idioma del equipo.*

Y una que no depende del idioma que elijas: **un mensaje de usuario nunca se escribe como literal
dentro de un servicio o controlador** — va por su clave en un catálogo. El catálogo se separa **por
propósito** (errores de dominio vs. validación), **nunca por idioma**: un objeto llamado por su
idioma se vuelve mentira en cuanto crece, y es justo lo que bloquea agregar un segundo idioma
después. Que exporte su tipo, para que un catálogo nuevo quede obligado a implementar todas las
claves.

## Autenticación y autorización
El rol/permiso se valida en el servidor contra la sesión autenticada — nunca confiando en un
campo del body o query que el cliente puede alterar (`req.body.role`, o `req.query.userId` como
única fuente de verdad de a quién pertenece el recurso).

El token se **verifica** (firma y expiración), nunca se decodifica sin validar como único chequeo.
Las rutas públicas se marcan explícitas, una por una; nunca se abre por default y se cierra
después. Y el rol se comprueba con el mecanismo del framework (decorador, middleware, política) —
nunca con un `if` inline comparando el rol dentro del controlador o del servicio, que es el que se
olvida en el endpoint siguiente.

## Validación de entrada
Valida con el sistema de tipos del framework (DTOs, schemas) en el borde de la request, no con
`if` repetidos dentro de la lógica de negocio — la validación repetida diverge con el tiempo.

Si el framework permite rechazar propiedades no declaradas, se prende: un campo de más que llega y
se ignora en silencio es un contrato que nadie está verificando.

## Persistencia y transacciones
Cualquier escritura que toque más de un registro relacionado es transaccional (todo o nada). Un
esquema tiene un único escritor declarado (`schema_owners` en `devflow.config.yml`) — dos ramas
que agregan una migración cada una mergean limpio en git y dejan la base rota.

## Migraciones
Append-only: nunca se edita una migración ya aplicada en un ambiente compartido, se agrega una
nueva que corrige. Cada migración es reversible (`down` real, no un `throw`).

## Async y colas
Todo reintento es idempotente (repetir el mismo mensaje dos veces no duplica el efecto). Todo job
que puede fallar tiene un destino explícito para el mensaje que agotó reintentos.

## Manejo de errores
Los códigos de error son consistentes con el resto del repo (no inventes un 5xx a medida donde ya
existe una convención de error de dominio con 4xx). El cuerpo de error sigue la forma ya usada en
el repo, no una nueva por endpoint. Si el framework trae excepciones estándar, se usan esas — una
jerarquía propia solo cuando el dominio la justifica y el plan la aprobó.

## Logging
Nunca se loguea un token, password, o payload de tarjeta completo — ni siquiera en nivel debug.
Enmascara o referencia por id. El logging pasa por el logger del framework, nunca por una escritura
a consola directa: así el nivel y el contexto quedan configurables en un solo lugar.

## Contratos de API
El contrato de entrada/salida de un endpoint es explícito y está declarado (DTO, schema, tipo con
anotaciones) — nunca un objeto anónimo devuelto directo desde el controlador. Un contrato implícito
se rompe sin que nada falle: el consumidor se entera en producción.

## Testing
Ver N1. Además: ningún mock se coloca exactamente sobre la costura donde vive el bug (eso
disfraza el fix en vez de probarlo).

## Convenciones del repo
Sigue la estructura de carpetas, nombres de archivo y estilo de importaciones ya presentes en el
repo — un archivo nuevo se nombra como sus vecinos, no como parecería "más correcto" en abstracto.
La estructura por dominio/feature suele envejecer mejor que las carpetas técnicas globales
(`controllers/`, `services/`), pero **manda lo que el repo ya hace**: media conversión es peor que
cualquiera de las dos consistentes.
