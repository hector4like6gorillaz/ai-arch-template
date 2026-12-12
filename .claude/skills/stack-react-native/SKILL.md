---
name: stack-react-native
description: Reglas y trampas específicas de React Native (usado por mobile-dev).
---

## No-negociables propios del stack
- Safe-area insets desde `useSafeAreaInsets()`, nunca desde una prop que se puede fingir.
- `testID` es API — un E2E runner (Maestro/Detox) selecciona sobre él; no se renombra sin grep
  primero.
- Ninguna llamada HTTP directa (`fetch` crudo) fuera del cliente HTTP central del repo, que
  maneja refresh de token.

## Comandos
- Test: `npm test`.
- Lint/typecheck: `npm run lint` / `npm run typecheck`.
- E2E: el flow de Maestro/Detox correspondiente, si `gates.e2e_required`.

## Trampas conocidas
- Un flow E2E que pasa en un emulador Android no garantiza nada en iOS — no son cross-platform
  automáticamente; si el runner falla el login en una plataforma, casi nada corre ahí.
- Cambiar la versión de la plataforma nativa (ej. Expo) puede cambiar el comportamiento por
  default de configuración nativa (edge-to-edge, permisos) sin que el código JS haya cambiado.
