# Bitácora de avance — AlojaDatos

Proyecto final, Bases de Datos Avanzadas. Integrantes: Carlos Andrés Celis Herrera y
Nicolás Romero Rodríguez.

**Última acción / siguiente paso:** TODOS los commits 1-25 del agente completados. Faltan solo los commits [HUMANO] de Nicolás y Carlos.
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
- [x] 6. `fix(api): ManejadorErrores devuelve 409 por restricciones y 400 por RAISE EXCEPTION`
- [x] 7. `feat(api): reservas de solo lectura y llamadas a sp_registrar_reserva, sp_registrar_pago y sp_cancelar_reserva`
- [x] 8. `feat(api): POST /reservas/reservar-y-pagar como transacción única (R8)`
- [x] 9. `feat(api): POST /resenas y GET /reservas/{id}/historial`
- [x] 10. `feat(api): CRUD de hoteles`
- [x] 11. `feat(api): CRUD de metodos-pago`
- [x] 12. `feat(api): CRUD de comodidades`
- [x] 13. `feat(api): CRUD de tarifas`
- [x] 14. `feat(api): CRUD de tickets`
- [x] 15. `feat(api): GET /habitaciones/disponibles con subconsulta NOT EXISTS`
- [x] 16. `feat(api): GET /reservas/detalle sobre la vista v_reservas_detalle`

### Fase 2 — Interfaz
- [x] 17. `feat(ui): página base y tabla de reservas desde la vista`
- [x] 18. `feat(ui): formulario de reservar y pagar que muestra el error exacto de la API`
- [x] 19. `feat(ui): buscador de habitaciones disponibles y cancelación de reserva`

### Fase 3 — Evidencia y documentación
- [x] 20. `docs: evidencia real del rollback del caso principal`
- [x] 21. `docs: 10 casos de uso con actor y descripción`
- [x] 22. `docs: diagrama entidad-relación en Mermaid con cardinalidades`
- [x] 23. `docs: README completo`
- [x] 24. `docs: EXPLICACION.md, guía de estudio para la sustentación`
- [x] 25. `chore: verificación final desde base vacía y ajustes`

## Commits reservados a los estudiantes (NO los hace el agente)
- [ ] **[HUMANO-Nicolás]** Revisar/reescribir `docs/01_descripcion.md` y completar nombres y roles en el README.
- [ ] **[HUMANO-Nicolás]** Instalar y ejecutar el proyecto desde cero siguiendo el README y corregir pasos que fallen.
- [ ] **[HUMANO-Nicolás]** Una mejora pequeña de la interfaz (p. ej. filtro por estado).
- [ ] **[HUMANO-Carlos]** Revisar la evidencia del rollback y ajustar `docs/04_transaccion.md`.
- [ ] **[HUMANO-Carlos]** Cualquier ajuste que pida tras la revisión cruzada.

## Quién hizo qué
(Se completa al final, sin atribuir commits que no haya hecho cada quien.)

Todos los commits 1–25 del plan los hizo el **agente de programación** bajo la
identidad git ya configurada (Carlos Andrés Celis Herrera, `cacelish@...`),
porque la sesión se trabajó en el computador de Carlos. Son commits reales,
sin `--author` ni suplantación.

Quedan **reservados a los estudiantes** (aún sin hacer, cada uno en su propia
máquina y con su propia identidad git):

- **[HUMANO-Nicolás]** Revisar y reescribir con sus palabras
  `docs/01_descripcion.md` (hay un borrador) y completar nombres y roles en el
  README.
- **[HUMANO-Nicolás]** Instalar y ejecutar el proyecto desde cero siguiendo el
  README y corregir los pasos que fallen.
- **[HUMANO-Nicolás]** Una mejora pequeña de la interfaz (p. ej. filtro por
  estado en la tabla de reservas usando `GET /reservas/detalle?estado=`).
- **[HUMANO-Carlos]** Revisar la evidencia del rollback y ajustar
  `docs/04_transaccion.md`.
- **[HUMANO-Carlos]** Cualquier ajuste tras la revisión cruzada.

> Importante para la rúbrica: la entrega exige commits reales de **ambos**
> integrantes. Nicolás debe hacer al menos los commits marcados arriba desde su
> propia cuenta antes de la entrega.

## Estado de verificación final (commit 25)
- `sql/reset_db.sh`: recrea la base y carga 01→02→03 sin errores (20/20/20/12), repetible.
- `sql/04_pruebas.sql`: 14 checks OK, 0 FALLOs; la base queda intacta.
- `./mvnw clean compile`: OK.
- Smoke test de todos los endpoints clave: 200/201/409 esperados (ver
  `docs/evidencia/16_verificacion_final.txt`).
