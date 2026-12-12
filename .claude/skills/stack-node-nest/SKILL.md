---
name: stack-node-nest
description: Reglas y trampas específicas de Node.js/NestJS. Se usa junto con backend-standards.
---

## No-negociables propios del stack

- DTOs con `class-validator` en el borde de cada controller — no validación manual repetida.
- Inyección de dependencias por constructor, nunca `new Service()` dentro de otra clase.
- Migraciones (TypeORM/Prisma) generadas con el CLI del ORM, nunca escritas SQL a mano si el
  proyecto ya usa el ORM para todo lo demás.

## Comandos

- Test: `npm test` (o el script equivalente del `package.json` de este repo — verificado por
  `/df-init`).
- Lint: `npm run lint`.
- Migración: el comando del ORM detectado (`typeorm migration:generate`, `prisma migrate dev`).

## Trampas conocidas de NestJS

- Un `@Injectable()` con estado mutable de instancia es un singleton compartido entre requests
  por default — un bug clásico de "datos de otro usuario aparecen aquí".
- Los guards de autorización se registran por módulo; agregar un endpoint a un controller no
  hereda automáticamente el guard si el controller nuevo no está en el módulo correcto.
