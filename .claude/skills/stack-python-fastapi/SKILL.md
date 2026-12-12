---
name: stack-python-fastapi
description: Reglas y trampas específicas de Python/FastAPI (o Django/Flask con ajustes menores).
---

## No-negociables propios del stack
- Modelos Pydantic para validación de entrada — no `dict` sin tipar en el handler.
- `async def` para I/O; si una dependencia no es async, se corre en threadpool explícito
  (`run_in_threadpool`), nunca bloqueando el loop de eventos.
- Migraciones con Alembic, autogeneradas y revisadas antes de aplicar — nunca editadas una vez
  aplicadas en un ambiente compartido.

## Comandos
- Test: `pytest`.
- Lint: `ruff` / `flake8` (el que tenga el repo).
- Migración: `alembic revision --autogenerate -m "<mensaje>"` / `alembic upgrade head`.

## Trampas conocidas
- Un handler `async def` que llama una librería síncrona bloqueante (ej. `requests` en vez de
  `httpx`) bloquea todo el event loop, no solo esa request.
- Los valores por default mutables (`def f(x=[])`) se comparten entre llamadas — el clásico bug
  de Python que parece un bug de negocio.
