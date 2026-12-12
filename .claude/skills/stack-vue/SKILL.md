---
name: stack-vue
description: Reglas y trampas específicas de Vue 3 / Nuxt.
---

## No-negociables propios del stack
- Composition API (`<script setup>`) consistente con el resto del repo — no mezclar con Options
  API en componentes nuevos si el repo ya migró.
- `computed()` para valores derivados; nunca recalcular en el template directamente si el cálculo
  no es trivial.
- Props tipadas con `defineProps<T>()`, no `props: Object` sin forma.

## Comandos
- Test: `npm test` (Vitest, típicamente).
- Lint: `npm run lint`.

## Trampas conocidas
- Mutar una prop directamente en el hijo rompe el flujo unidireccional y produce warnings que se
  ignoran hasta que el estado del padre se desincroniza de verdad.
- Un `watch` sin `{ immediate: true }` donde se esperaba el valor inicial no dispara la primera
  vez — bug clásico de "no corre al cargar".
