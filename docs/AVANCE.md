# Bitácora de avance — AlojaDatos

Proyecto final, Bases de Datos Avanzadas. Integrantes: Carlos Andrés Celis Herrera y
Nicolás Romero Rodríguez.

**Última acción / siguiente paso:** terminados los commits 1-5 (fase 0, SQL).
Siguiente: commit 6 (arreglar ManejadorErrores y application.properties con variables
de entorno).

## Entorno verificado
- Java 24, Maven wrapper (`./mvnw`) funciona; el proyecto compila.
- PostgreSQL 17 corriendo; `psql` en `/Library/PostgreSQL/17/bin`.
- Base de pruebas `alojadatos_dev` (usuario `postgres`, clave `postgres`).
- Los 3 scripts SQL cargan en orden 01→02→03 (conteos 20/20/20/12). Verificado.
- No hay `LINEAMIENTOS.md` ni `.docx` en la carpeta; se trabaja con la rúbrica del prompt.

## Plan de commits (quien los hace: el agente, salvo los marcados [HUMANO])

### Fase 0 — Repositorio
- [x] 1. `chore: estructura inicial del repositorio y .gitignore`
- [x] 2. `feat(sql): scripts de creación y datos (01_create.sql y 02_datos.sql), movidos a sql/`
- [x] 3. `feat(sql): procedimientos, triggers, vista, índices y caso principal sp_reservar_y_pagar (03)`
- [x] 4. `feat(sql): script sql/reset_db.sh que recrea la base y carga 01→02→03`
- [x] 5. `test(sql): 04_pruebas.sql con pruebas de procedimientos, triggers y rollback`

### Fase 1 — API
- [ ] 6. `fix(api): ManejadorErrores devuelve 409 por restricciones y 400 por RAISE EXCEPTION`
- [ ] 7. `feat(api): reservas de solo lectura y llamadas a sp_registrar_reserva, sp_registrar_pago y sp_cancelar_reserva`
- [ ] 8. `feat(api): POST /reservas/reservar-y-pagar como transacción única (R8)`
- [ ] 9. `feat(api): POST /resenas y GET /reservas/{id}/historial`
- [ ] 10. `feat(api): CRUD de hoteles`
- [ ] 11. `feat(api): CRUD de metodos-pago`
- [ ] 12. `feat(api): CRUD de comodidades`
- [ ] 13. `feat(api): CRUD de tarifas`
- [ ] 14. `feat(api): CRUD de tickets`
- [ ] 15. `feat(api): GET /habitaciones/disponibles con subconsulta NOT EXISTS`
- [ ] 16. `feat(api): GET /reservas/detalle sobre la vista v_reservas_detalle`

### Fase 2 — Interfaz
- [ ] 17. `feat(ui): página base y tabla de reservas desde la vista`
- [ ] 18. `feat(ui): formulario de reservar y pagar que muestra el error exacto de la API`
- [ ] 19. `feat(ui): buscador de habitaciones disponibles y cancelación de reserva`

### Fase 3 — Evidencia y documentación
- [ ] 20. `docs: evidencia real del rollback del caso principal`
- [ ] 21. `docs: 10 casos de uso con actor y descripción`
- [ ] 22. `docs: diagrama entidad-relación en Mermaid con cardinalidades`
- [ ] 23. `docs: README completo`
- [ ] 24. `docs: EXPLICACION.md, guía de estudio para la sustentación`
- [ ] 25. `chore: verificación final desde base vacía y ajustes`

## Commits reservados a los estudiantes (NO los hace el agente)
- [ ] **[HUMANO-Nicolás]** Revisar/reescribir `docs/01_descripcion.md` y completar nombres y roles en el README.
- [ ] **[HUMANO-Nicolás]** Instalar y ejecutar el proyecto desde cero siguiendo el README y corregir pasos que fallen.
- [ ] **[HUMANO-Nicolás]** Una mejora pequeña de la interfaz (p. ej. filtro por estado).
- [ ] **[HUMANO-Carlos]** Revisar la evidencia del rollback y ajustar `docs/04_transaccion.md`.
- [ ] **[HUMANO-Carlos]** Cualquier ajuste que pida tras la revisión cruzada.

## Quién hizo qué
(Se completa al final, sin atribuir commits que no haya hecho cada quien.)
