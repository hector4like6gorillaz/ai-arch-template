---
name: stack-react-next
description: Reglas y trampas específicas de React/Next.js.
---

## No-negociables propios del stack
- Server Components por default; `"use client"` solo donde de verdad hace falta interactividad.
- Data fetching en paralelo cuando dos llamadas no dependen entre sí (`Promise.all`), no
  encadenadas por comodidad.
- Ningún import de barril (`index.ts` que re-exporta todo un directorio) para un componente
  pesado — infla el bundle de quien solo necesita uno.

## Comandos
- Test: `npm test` (Vitest/Jest, según el repo).
- Lint: `npm run lint`.

## Trampas conocidas
- Un componente cliente que importa una librería pesada del lado servidor la arrastra al bundle
  del navegador si no está detrás de un `dynamic()` con `ssr: false` cuando corresponde.
- `useEffect` usado para derivar un valor que podría calcularse directamente en el render duplica
  renders innecesarios.
