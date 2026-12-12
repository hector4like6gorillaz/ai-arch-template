---
name: frontend-standards
description: Reglas de código para el lado cliente de este proyecto (web o móvil). Lee el Index;
  abre una sección profunda solo cuando aplica, con offset+limit.
---

## Principio de gobierno
Igual que backend: el código nuevo cumple el estándar; el existente mejora solo donde la tarea ya
lo toca. La deuda fuera de ese footprint va a `docs/TECH-DEBT-<dev>.md`, nunca al repo de
producto.

**Agnóstico de framework a propósito.** Lo propio de React/Vue/RN vive en
`.claude/skills/stack-<stack>/SKILL.md`, y lo propio de este repo en
`CODING-STANDARDS-FRONTEND-<repo>.md`, que escribe `/df-init` citando `archivo:línea` reales.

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
| [N1](#n1-ninguna-prueba-consagra-el-defecto) | Ninguna prueba consagra el defecto | Igual que backend — se arregla, no se rodea |
| [N2](#n2-verde-en-unitarias-no-es-hecho) | Verde en unitarias no es *hecho* — se verifica en navegador/dispositivo real (Fase 7) | Un componente puede pasar snapshot tests y verse roto en la pantalla real |
| [N3](#n3-nunca-fallar-en-silencio) | Nunca fallar en silencio — todo error de red/estado surfacea un mensaje visible | Un catch vacío deja al usuario mirando una pantalla que "no hace nada" |
| [N4](#n4-key-de-lista-desde-un-id-real) | `key` de lista siempre desde un id real, nunca el índice | El índice cambia cuando la lista se reordena o filtra, y el framework confunde instancias |
| [N5](#n5-insetstamaños-desde-el-hook-de-plataforma) | Insets/tamaños de pantalla desde el hook de la plataforma, nunca por prop hardcodeado | Un valor fijo pasado por prop se puede "fingir" y esconde el bug real de layout |
| [N6](#n6-sin-librería-de-estado-global-nueva-sin-aprobación) | No hay librería de estado global nueva sin que el plan la apruebe | Introduce un patrón nuevo a mitad de una tarea que nadie más en el repo usa |
| [N7](#n7-idioma--decisión-del-proyecto) | Idioma: **[definir en el setup]** — qué texto va en qué idioma | Mismo motivo que en backend; y aquí además lo ve el usuario |
| [N8](#n8-todo-mock-dice-quién-lo-reemplaza) | Todo mock que se queda lleva `// MOCK: lo reemplaza <TASK-ID>`, y la pantalla que lo consume lo dice arriba | Sin eso nadie sabe qué pantalla ya es real y cuál finge — y lo segundo se entrega sin que nadie lo note |

### Secciones profundas

| Sección | Resumen | Ábrela cuando… |
|---|---|---|
| [Render y memoización](#render-y-memoización) | Memoiza lo que cruza un límite de render; evita recomputar en cada render | Tocas un componente con listas o contexto compartido |
| [Estado y datos](#estado-y-datos) | Hooks + contexto por dominio; sin store global salvo el ya existente | Agregas estado que más de un componente comparte |
| [Async y efectos](#async-y-efectos) | Los efectos no computan, disparan; cancelación en el cleanup | Agregas un efecto con una llamada de red |
| [Navegación](#navegación) | Los parámetros de ruta son la fuente de verdad, no una prop duplicada | Tocas una pantalla que recibe parámetros de navegación |
| [Formularios y validación](#formularios-y-validación) | Validación visible antes del submit, mensaje de error específico | Agregas o cambias un formulario |
| [Accesibilidad](#accesibilidad) | Elementos interactivos con rol/label; contraste verificado | Agregas un control interactivo nuevo |
| [Testing](#testing) | Testing Library sobre comportamiento visible, no detalles de implementación | Escribes o cambias un test |
| [Convenciones del repo](#convenciones-del-repo) | Estructura y nombres ya presentes | Creas un archivo nuevo |

## No-negociables

### N1. Ninguna prueba consagra el defecto
Igual criterio que backend — verificado apartando el fix con `stash`.

### N2. Verde en unitarias no es *hecho*
La Fase 7 exige el navegador (o el dispositivo, si es mobile) real, no solo la suite.

### N3. Nunca fallar en silencio
```tsx
// NO
try { await save(form); } catch {}

// SÍ
try { await save(form); } catch (err) {
  setError('No se pudo guardar. Intenta de nuevo.');
  logger.error('save failed', err);
}
```

### N4. `key` desde un id real
```tsx
// NO
items.map((item, i) => <Row key={i} {...item} />)

// SÍ
items.map((item) => <Row key={item.id} {...item} />)
```

### N5. Insets/tamaños desde el hook de plataforma
```tsx
// NO — el valor llega fingido por prop y esconde el bug real
function TabBar({ safeAreaInsets }) { const bottom = safeAreaInsets.bottom; }

// SÍ
function TabBar() { const { bottom } = useSafeAreaInsets(); }
```

### N6. Sin librería de estado global nueva sin aprobación
Si el plan no la incluyó explícitamente, se resuelve con hooks + contexto por dominio, como el
resto del repo — y si de verdad hace falta una librería nueva, se pregunta antes de agregarla.

### N7. Idioma — decisión del proyecto

> ⚠️ **Sin instanciar.** Llena esto en el setup y borra el aviso. Debe coincidir con el N7 de
> `backend-standards`: dos mitades del mismo producto hablando idiomas distintos es un defecto que
> ve el usuario.

| Qué | Idioma |
|---|---|
| Todo texto visible en pantalla | **[definir]** |
| Código: componentes, hooks, props, claves | **[definir]** |
| Comentarios y docstrings | **[definir]** |

### N8. Todo mock dice quién lo reemplaza

**La regla.** Un dato de mentira que se queda en el repo lleva, en la línea de arriba:

```ts
// MOCK: lo reemplaza TASK-07
export const SLA_THRESHOLDS = [ ... ]
```

Y la pantalla que todavía come mocks lo declara en el docstring de su módulo, con la lista de qué
finge y qué ya es real. El `<TASK-ID>` es obligatorio: **"mock" sin dueño es un mock para siempre.**
Si de verdad no se sabe qué historia lo reemplaza, se escribe `// MOCK: sin dueño — preguntar`, y
eso es una duda que va al dueño, no una nota que se queda.

**Por qué.** En el proyecto donde nació esta regla, un frontend llegó a **44 mocks en dos archivos,
consumidos por 12 pantallas**, y nada en el código distinguía lo real de lo fingido: la única forma
de saberlo era abrir cada pantalla y seguir sus imports a mano. Con el marcador,
`grep -rn "MOCK:" .` da el inventario en un segundo.

**Lo que esta regla NO es:** permiso para dejar mocks. Que el marcador sea obligatorio no vuelve el
mock la opción por default — un mock con buena pinta se entrega y nadie lo nota, mientras un hueco
visible grita que falta algo. La decisión de mockear se toma **al planear**, en la tabla de *Datos
que la superficie necesita y quién los produce* del `plan.md`, y la toma el dueño.

## Render y memoización
Memoiza el valor que cruza un límite de render (contexto, prop de función) con la primitiva del
framework; no memoices todo por reflejo — memoizar de más también cuesta.

## Estado y datos
Un dominio, un hook + contexto. No se mezcla estado de dos dominios en un mismo provider.

## Async y efectos
Un efecto dispara trabajo (fetch, suscripción); no computa un valor derivado — eso es un memo. Si
el efecto suscribe algo, el cleanup cancela.

## Navegación
Los parámetros de ruta se leen de la navegación, no se duplican en una prop separada que puede
desincronizarse.

## Formularios y validación
El error se muestra en el campo específico, con el mensaje que dice qué corregir — no un genérico
"algo salió mal" para todo el formulario.

## Accesibilidad
Todo control interactivo tiene un rol/label accesible; el contraste de texto sobre fondo se
verifica, no se asume.

## Testing
Se testea el comportamiento visible al usuario (Testing Library o equivalente), no detalles
internos de implementación que cambian sin que el comportamiento cambie.

## Convenciones del repo
Igual criterio que backend: un archivo nuevo se nombra y ubica como sus vecinos.
