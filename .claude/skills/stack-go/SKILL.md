---
name: stack-go
description: Reglas y trampas específicas de Go.
---

## No-negociables propios del stack
- Todo error se maneja explícitamente (`if err != nil`) — nunca se descarta con `_`.
- Context (`context.Context`) propagado en toda la cadena de una request, con timeout/cancelación
  real, no ignorado.
- Migraciones con la herramienta ya en uso en el repo (`golang-migrate`, `goose`), versionadas.

## Comandos
- Test: `go test ./...`.
- Lint: `golangci-lint run`.
- Migración: el comando de la herramienta detectada.

## Trampas conocidas
- Una goroutine lanzada sin esperar (`go func(){...}()`) dentro de un handler de request puede
  seguir viva después de que la request terminó, con una referencia al contexto ya cancelado.
- Cerrar el `Body` de una response HTTP se olvida con frecuencia y filtra conexiones.
