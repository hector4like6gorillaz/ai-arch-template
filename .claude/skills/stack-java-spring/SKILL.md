---
name: stack-java-spring
description: Reglas y trampas específicas de Java/Spring Boot.
---

## No-negociables propios del stack
- `@Valid` + Bean Validation en el DTO de entrada de cada controller.
- Transacciones con `@Transactional` a nivel de servicio, no repartidas entre varias llamadas al
  repositorio sin una transacción que las englobe.
- Migraciones con Flyway/Liquibase, versionadas y nunca editadas una vez aplicadas en un ambiente
  compartido.

## Comandos
- Test: `mvn test` / `gradle test` (el que use este repo).
- Lint: el analizador ya configurado (Checkstyle/Spotless), no uno nuevo.
- Migración: el script de Flyway/Liquibase del repo.

## Trampas conocidas
- Un bean `@Service` con un campo mutable no thread-safe se comparte entre requests por default.
- `@Transactional` en un método privado o llamado desde dentro de la misma clase no aplica el
  proxy de Spring — la transacción simplemente no ocurre, y no hay error visible.
