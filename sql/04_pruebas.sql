/* =====================================================================
   04_pruebas.sql — pruebas automatizadas de la capa SQL
   Proyecto: AlojaDatos
   Motor: PostgreSQL 16+ (PL/pgSQL)

   QUÉ PRUEBA
     SECCIÓN 1 · Restricciones del DDL (CHECK, FK, UNIQUE) que DEBEN fallar.
     SECCIÓN 2 · Procedimientos del caso de uso (reservar, pagar, cancelar).
     SECCIÓN 3 · Triggers (reseña BEFORE e historial AFTER).
     SECCIÓN 4 · Rollback del caso principal sp_reservar_y_pagar (R8):
                 si el pago falla, la reserva del paso 1 se deshace entera.
     SECCIÓN 5 · Prueba de concurrencia (manual, en tres sesiones). Documentada
                 al final; NO se ejecuta sola.

   CÓMO EJECUTARLO
     Sobre la base recién recreada con sql/reset_db.sh:
       psql -U postgres -d alojadatos_dev -f sql/04_pruebas.sql
     Las secciones 1 a 4 se ejecutan solas y van imprimiendo OK/FALLO con
     RAISE NOTICE. Cada prueba usa un bloque DO con savepoint implícito
     (BEGIN ... EXCEPTION), así una prueba no contamina a la siguiente ni deja
     datos de más: lo que insertan las pruebas de la sección 4 se revierte.

   REQUISITOS: 01, 02 y 03 ya cargados (reset_db.sh lo hace).
   ===================================================================== */


/* =====================================================================
   SECCIÓN 1 · RESTRICCIONES DEL DDL (deben fallar)
   Cada bloque intenta un INSERT inválido; se espera que PostgreSQL lo
   rechace. El bloque atrapa la excepción y reporta OK; si el INSERT pasara,
   reporta FALLO.
   ===================================================================== */

-- 1.1 CHECK: capacidad <= 0 en habitacion
DO $$
BEGIN
    INSERT INTO habitacion (hotel_id, numero_habitacion, estado, tipo, capacidad, precio_base)
    VALUES (1, 999, 'Disponible', 'Individual', 0, 150000.00);
    RAISE NOTICE 'FALLO 1.1: el CHECK de capacidad no rechazó capacidad = 0';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK 1.1: CHECK rechazó capacidad = 0';
END $$;

-- 1.2 FK: anfitrion_id inexistente en hotel
DO $$
BEGIN
    INSERT INTO hotel (anfitrion_id, nombre, descripcion, direccion, ciudad, estado)
    VALUES (9999, 'Hotel Fantasma', 'Prueba de FK', 'Calle Falsa 123', 'Bogotá', 'Activo');
    RAISE NOTICE 'FALLO 1.2: la FK no rechazó un anfitrion_id inexistente';
EXCEPTION WHEN foreign_key_violation THEN
    RAISE NOTICE 'OK 1.2: FK rechazó anfitrion_id inexistente';
END $$;

-- 1.3 UNIQUE: email duplicado en usuario
DO $$
BEGIN
    INSERT INTO usuario (nombre, email, contrasena, estado)
    VALUES ('Usuario Duplicado', 'carlos.perez@email.com', 'password123', 'Activo');
    RAISE NOTICE 'FALLO 1.3: el UNIQUE no rechazó un email duplicado';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'OK 1.3: UNIQUE rechazó email duplicado';
END $$;

-- 1.4 CHECK condicional: ticket 'Cerrado' exige solución (RN-15)
DO $$
BEGIN
    INSERT INTO ticket (reserva_id, descripcion, estado, solucion)
    VALUES (1, 'Prueba de ticket cerrado sin solución', 'Cerrado', NULL);
    RAISE NOTICE 'FALLO 1.4: el CHECK no exigió solución al cerrar el ticket';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK 1.4: CHECK exigió solución para estado Cerrado';
END $$;


/* =====================================================================
   SECCIÓN 2 · PROCEDIMIENTOS DEL CASO DE USO
   Camino feliz (registrar -> pagar -> cancelar) y un error esperado.
   Todo dentro de un bloque DO que al final hace RAISE EXCEPTION 'ROLLBACK_PRUEBA'
   para deshacer lo insertado: la prueba no deja datos nuevos en la base.
   ===================================================================== */
DO $$
DECLARE
    v_reserva_id INT;
    v_pago_id    INT;
    v_penalidad  NUMERIC;
    v_reembolso  NUMERIC;
    v_estado     VARCHAR;
BEGIN
    -- 2.1 Registrar una reserva (huésped 4, hotel 1, hab 101, fechas futuras)
    CALL sp_registrar_reserva(4, 1, 101, CURRENT_DATE + 60, CURRENT_DATE + 63, 2, v_reserva_id);
    IF v_reserva_id IS NULL THEN
        RAISE NOTICE 'FALLO 2.1: sp_registrar_reserva no devolvió id';
    ELSE
        RAISE NOTICE 'OK 2.1: reserva registrada (id=%)', v_reserva_id;
    END IF;

    -- 2.2 Pagar esa reserva: queda 'Confirmada'
    CALL sp_registrar_pago(v_reserva_id, 1, fn_total_reserva(v_reserva_id), v_pago_id);
    SELECT estado INTO v_estado FROM reserva WHERE id = v_reserva_id;
    IF v_estado = 'Confirmada' AND v_pago_id IS NOT NULL THEN
        RAISE NOTICE 'OK 2.2: pago registrado (id=%) y reserva Confirmada', v_pago_id;
    ELSE
        RAISE NOTICE 'FALLO 2.2: estado=% pago_id=%', v_estado, v_pago_id;
    END IF;

    -- 2.3 Pagar dos veces la misma reserva debe fallar
    BEGIN
        CALL sp_registrar_pago(v_reserva_id, 1, fn_total_reserva(v_reserva_id), v_pago_id);
        RAISE NOTICE 'FALLO 2.3: permitió un segundo pago';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK 2.3: rechazó el segundo pago (%).', SQLERRM;
    END;

    -- 2.4 Cancelar con 60 días de anticipación: penalidad 0, reembolso = total
    CALL sp_cancelar_reserva(v_reserva_id, 4, v_penalidad, v_reembolso);
    SELECT estado INTO v_estado FROM reserva WHERE id = v_reserva_id;
    IF v_estado = 'Cancelada' AND v_penalidad = 0 THEN
        RAISE NOTICE 'OK 2.4: reserva Cancelada, penalidad=% reembolso=%', v_penalidad, v_reembolso;
    ELSE
        RAISE NOTICE 'FALLO 2.4: estado=% penalidad=%', v_estado, v_penalidad;
    END IF;

    -- Deshace todo lo insertado por esta sección
    RAISE EXCEPTION 'ROLLBACK_PRUEBA';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'ROLLBACK_PRUEBA' THEN
        RAISE NOTICE 'ERROR INESPERADO en sección 2: %', SQLERRM;
    END IF;
END $$;


/* =====================================================================
   SECCIÓN 3 · TRIGGERS
   ===================================================================== */

-- 3.1 Trigger BEFORE de reseña: rechaza reseña de reserva NO finalizada.
--     La reserva 3 está 'Pendiente' en 02_datos.sql.
DO $$
BEGIN
    INSERT INTO resena (reserva_id, tipo_autor, puntuacion, fecha, comentario)
    VALUES (3, 'Huesped', 5, CURRENT_DATE, 'Reseña inválida: reserva no finalizada');
    RAISE NOTICE 'FALLO 3.1: permitió reseñar una reserva no finalizada';
EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'OK 3.1: trigger BEFORE rechazó reseña (%).', SQLERRM;
END $$;

-- 3.2 Trigger AFTER de historial: un cambio de estado sin app.usuario_id
--     definido debe ser rechazado (historial_estado.usuario_id es NOT NULL).
DO $$
BEGIN
    PERFORM set_config('app.usuario_id', '', true);  -- sin responsable
    UPDATE reserva SET estado = 'Finalizada' WHERE id = 12;  -- 12 está 'Confirmada'
    RAISE NOTICE 'FALLO 3.2: permitió cambiar estado sin responsable';
    RAISE EXCEPTION 'ROLLBACK_PRUEBA';
EXCEPTION
    WHEN raise_exception THEN
        IF SQLERRM = 'ROLLBACK_PRUEBA' THEN
            RAISE NOTICE 'OK 3.2 (deshecho)';
        ELSE
            RAISE NOTICE 'OK 3.2: trigger AFTER exigió responsable (%).', SQLERRM;
        END IF;
END $$;

-- 3.3 Trigger AFTER de historial: con responsable definido, un cambio de
--     estado SÍ se audita (escribe una fila en historial_estado).
DO $$
DECLARE
    v_antes INT;
    v_despues INT;
BEGIN
    SELECT count(*) INTO v_antes FROM historial_estado WHERE reserva_id = 12;
    PERFORM set_config('app.usuario_id', '9', true);  -- administrador
    UPDATE reserva SET estado = 'Finalizada' WHERE id = 12;
    SELECT count(*) INTO v_despues FROM historial_estado WHERE reserva_id = 12;
    IF v_despues = v_antes + 1 THEN
        RAISE NOTICE 'OK 3.3: el cambio de estado quedó auditado (historial +1)';
    ELSE
        RAISE NOTICE 'FALLO 3.3: historial antes=% despues=%', v_antes, v_despues;
    END IF;
    RAISE EXCEPTION 'ROLLBACK_PRUEBA';  -- deshace el cambio y su auditoría
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'ROLLBACK_PRUEBA' THEN
        RAISE NOTICE 'ERROR INESPERADO en 3.3: %', SQLERRM;
    END IF;
END $$;


/* =====================================================================
   SECCIÓN 4 · ROLLBACK DEL CASO PRINCIPAL (R8)
   sp_reservar_y_pagar hace: (1) registrar la reserva, (2) registrar el pago.
   Si el pago falla (método inactivo), la reserva del paso 1 debe deshacerse:
   una sola transacción, todo o nada. Se compara por CONTEO de filas, no por
   ids: PostgreSQL consume ids de identidad aunque haga rollback.
   ===================================================================== */
DO $$
DECLARE
    v_r0 INT; v_i0 INT; v_p0 INT; v_h0 INT;
    v_r1 INT; v_i1 INT; v_p1 INT; v_h1 INT;
    v_metodo_inactivo INT;
    v_reserva_id INT; v_pago_id INT;
BEGIN
    -- Conteo inicial
    SELECT count(*) INTO v_r0 FROM reserva;
    SELECT count(*) INTO v_i0 FROM incluye;
    SELECT count(*) INTO v_p0 FROM pago;
    SELECT count(*) INTO v_h0 FROM historial_estado;

    -- Método de pago inactivo para forzar el fallo en el paso 2
    INSERT INTO metodo_pago (nombre, activo) VALUES ('Cheque (prueba)', FALSE)
    RETURNING id INTO v_metodo_inactivo;

    -- Caso principal con método inactivo: debe lanzar excepción
    BEGIN
        CALL sp_reservar_y_pagar(4, 1, 101, CURRENT_DATE + 70, CURRENT_DATE + 73, 2,
                                 v_metodo_inactivo, v_reserva_id, v_pago_id);
        RAISE NOTICE 'FALLO 4: no lanzó excepción con método inactivo';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK 4.1: rechazó el pago con método inactivo (%).', SQLERRM;
    END;

    -- Conteo tras el fallo: debe ser idéntico al inicial (la reserva del
    -- paso 1 se deshizo con el pago). Comparamos contra v_*0 más el método
    -- de pago insertado arriba, que no toca estas cuatro tablas.
    SELECT count(*) INTO v_r1 FROM reserva;
    SELECT count(*) INTO v_i1 FROM incluye;
    SELECT count(*) INTO v_p1 FROM pago;
    SELECT count(*) INTO v_h1 FROM historial_estado;

    IF v_r1 = v_r0 AND v_i1 = v_i0 AND v_p1 = v_p0 AND v_h1 = v_h0 THEN
        RAISE NOTICE 'OK 4.2: rollback correcto. Conteos iguales (r=% i=% p=% h=%)',
            v_r1, v_i1, v_p1, v_h1;
    ELSE
        RAISE NOTICE 'FALLO 4.2: conteos cambiaron. antes(r=% i=% p=% h=%) despues(r=% i=% p=% h=%)',
            v_r0, v_i0, v_p0, v_h0, v_r1, v_i1, v_p1, v_h1;
    END IF;

    -- Ahora con un método activo (id 1): debe subir todo (+1 reserva, +1 incluye,
    -- +1 pago, +3 historial: insert reserva, insert pago, update reserva a Confirmada)
    CALL sp_reservar_y_pagar(4, 1, 101, CURRENT_DATE + 70, CURRENT_DATE + 73, 2,
                             1, v_reserva_id, v_pago_id);
    SELECT count(*) INTO v_r1 FROM reserva;
    SELECT count(*) INTO v_i1 FROM incluye;
    SELECT count(*) INTO v_p1 FROM pago;
    SELECT count(*) INTO v_h1 FROM historial_estado;
    IF v_r1 = v_r0 + 1 AND v_i1 = v_i0 + 1 AND v_p1 = v_p0 + 1 AND v_h1 = v_h0 + 3 THEN
        RAISE NOTICE 'OK 4.3: caso exitoso. +1 reserva, +1 incluye, +1 pago, +3 historial';
    ELSE
        RAISE NOTICE 'FALLO 4.3: deltas r=% i=% p=% h=%',
            v_r1 - v_r0, v_i1 - v_i0, v_p1 - v_p0, v_h1 - v_h0;
    END IF;

    -- Deshace todo lo de esta sección (reserva, pago, método de prueba)
    RAISE EXCEPTION 'ROLLBACK_PRUEBA';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'ROLLBACK_PRUEBA' THEN
        RAISE NOTICE 'ERROR INESPERADO en sección 4: %', SQLERRM;
    END IF;
END $$;


/* =====================================================================
   SECCIÓN 5 · PRUEBA DE CONCURRENCIA (manual, tres sesiones)
   Registro simultáneo de reservas sobre la misma habitación.
   Procedimiento probado: sp_registrar_reserva.

   MECANISMO QUE SE PRUEBA
   - sp_registrar_reserva hace SELECT ... FOR UPDATE sobre la fila de
     habitacion (nivel READ COMMITTED, el de PostgreSQL por defecto).
   - Una segunda transacción que quiera reservar esa MISMA habitación espera
     en ese candado hasta que la primera termine (COMMIT o ROLLBACK).
   - Al despertar, el procedimiento vuelve a mirar las reservas: si la
     primera hizo COMMIT, ve su reserva y rechaza el cruce; si hizo ROLLBACK,
     la habitación sigue libre y la segunda reserva se registra.

   CÓMO EJECUTAR (pgAdmin 4 o tres sesiones de psql)
   - Abra TRES sesiones sobre la MISMA base: A, B y C. Cada una es una
     conexión distinta; eso es lo que simula a dos usuarios a la vez.
   - Ejecute sentencia por sentencia siguiendo el orden de los pasos numerados,
     saltando entre sesiones según indica cada paso.
   - BEGIN abre una transacción manual en esa sesión; no se cierra hasta que
     ejecute COMMIT o ROLLBACK en esa misma sesión.

   Usa ids 9001-9004 para no chocar con los datos de 02_datos.sql.
   ===================================================================== */

/* ---------------------------------------------------------------------
   PASO 0 · PREPARACIÓN  (una sola vez, en cualquier sesión, autocommit)
   --------------------------------------------------------------------- */
-- INSERT INTO usuario (id, nombre, email, contrasena) OVERRIDING SYSTEM VALUE VALUES
--   (9001, 'Huesped Uno',    'conc1@test.com', 'x'),
--   (9002, 'Huesped Dos',    'conc2@test.com', 'x'),
--   (9003, 'Anfitrion Conc', 'conc3@test.com', 'x'),
--   (9004, 'Inspector Conc', 'conc4@test.com', 'x');
-- INSERT INTO huesped    VALUES (9001), (9002);
-- INSERT INTO anfitrion  VALUES (9003);
-- INSERT INTO inspector  VALUES (9004);
-- INSERT INTO hotel (id, anfitrion_id, inspector_id, nombre, direccion, ciudad, estado, certificado)
--   OVERRIDING SYSTEM VALUE VALUES
--   (9001, 9003, 9004, 'Hotel Concurrencia', 'Calle 1', 'Bogota', 'Activo', 'CERT-CONC');
-- INSERT INTO habitacion (hotel_id, numero_habitacion, estado, tipo, capacidad, precio_base) VALUES
--   (9001, 901, 'Disponible', 'Doble', 2, 100000),
--   (9001, 902, 'Disponible', 'Doble', 2, 100000);

/* PRUEBA C-1 · MISMA HABITACIÓN, A CONFIRMA (COMMIT)
   Esperado: B se queda esperando; cuando A confirma, B recibe el error
             "ya está reservada" y solo queda UNA reserva. */
-- 1 · SESIÓN A
-- BEGIN;
-- 2 · SESIÓN A  (reserva la 901; el candado queda tomado hasta el COMMIT)
-- CALL sp_registrar_reserva(9001, 9001, 901, CURRENT_DATE + 30, CURRENT_DATE + 33, 2);
-- 3 · SESIÓN B  (misma habitación, fechas que se cruzan; se queda esperando)
-- CALL sp_registrar_reserva(9002, 9001, 901, CURRENT_DATE + 31, CURRENT_DATE + 34, 2);
-- 4 · SESIÓN C  (observador: mientras B espera)
-- SELECT pid, state, wait_event_type, wait_event, left(query, 60) AS consulta
-- FROM pg_stat_activity
-- WHERE datname = current_database() AND pid <> pg_backend_pid() AND state <> 'idle';
-- SELECT locktype, mode, granted FROM pg_locks WHERE NOT granted;
-- 5 · SESIÓN A  (libera el candado confirmando)
-- COMMIT;
-- 6 · SESIÓN B  → ERROR: la habitación 901 ya está reservada entre ...
-- 7 · SESIÓN C  (verificación: solo UNA reserva en la 901)
-- SELECT r.id, r.huesped_id, i.numero_habitacion, r.fecha_inicio, r.fecha_fin, r.estado
-- FROM reserva r JOIN incluye i ON i.reserva_id = r.id
-- WHERE i.hotel_id = 9001 ORDER BY r.id;

/* PRUEBA C-2 · MISMA HABITACIÓN, A DESHACE (ROLLBACK)
   Esperado: B espera, y al hacer A ROLLBACK, B SÍ registra su reserva. */
-- 8 · SESIÓN A
-- BEGIN;
-- CALL sp_registrar_reserva(9001, 9001, 901, CURRENT_DATE + 40, CURRENT_DATE + 43, 2);
-- 9 · SESIÓN B  (queda esperando otra vez)
-- CALL sp_registrar_reserva(9002, 9001, 901, CURRENT_DATE + 41, CURRENT_DATE + 44, 2);
-- 10 · SESIÓN A  (cancela: la reserva de A desaparece y el candado se libera)
-- ROLLBACK;
-- 11 · SESIÓN B  → responde con p_reserva_id: la reserva de B quedó registrada.

/* PRUEBA C-3 · HABITACIONES DISTINTAS NO SE BLOQUEAN ENTRE SÍ
   Esperado: B (habitación 902) NO espera aunque A tenga tomada la 901.
   El candado es por FILA de habitación, no por tabla ni por hotel. */
-- 13 · SESIÓN A
-- BEGIN;
-- CALL sp_registrar_reserva(9001, 9001, 901, CURRENT_DATE + 50, CURRENT_DATE + 53, 2);
-- 14 · SESIÓN B  (otra habitación del mismo hotel; responde al instante)
-- CALL sp_registrar_reserva(9002, 9001, 902, CURRENT_DATE + 50, CURRENT_DATE + 53, 2);
-- 15 · SESIÓN A
-- ROLLBACK;

/* LIMPIEZA · deja la base como estaba (cualquier sesión, autocommit) */
-- DELETE FROM historial_estado WHERE usuario_id IN (9001, 9002, 9003, 9004);
-- DELETE FROM reserva          WHERE huesped_id IN (9001, 9002);
-- DELETE FROM hotel            WHERE id = 9001;
-- DELETE FROM usuario          WHERE id BETWEEN 9001 AND 9004;
