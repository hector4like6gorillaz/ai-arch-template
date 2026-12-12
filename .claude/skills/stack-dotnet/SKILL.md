---
name: stack-dotnet
description: Reglas y trampas específicas de .NET/ASP.NET Core.
---

## No-negociables propios del stack
- Validación con `DataAnnotations`/`FluentValidation` en el modelo de entrada, no `if` sueltos en
  el controller.
- `async`/`await` de punta a punta — nunca `.Result`/`.Wait()` sobre una tarea async (deadlock
  clásico en contexto de request).
- Migraciones EF Core generadas con `dotnet ef migrations add`, nunca SQL a mano si el resto del
  repo usa EF.

## Comandos
- Test: `dotnet test`.
- Lint/format: `dotnet format` (o el analizador configurado en el `.editorconfig` del repo).
- Migración: `dotnet ef migrations add <Nombre>` / `dotnet ef database update`.

## Trampas conocidas
- `IHttpContextAccessor` inyectado en un servicio `Singleton` puede filtrar el contexto de un
  request anterior si el servicio guarda estado de instancia.
- Un `DbContext` compartido entre requests (mal registrado como Singleton en vez de Scoped) causa
  errores de concurrencia intermitentes, difíciles de reproducir.
