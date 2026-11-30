/* =====================================================================
   03_procedimientos_triggers.sql
   Entrega 2 - Ítem 2.4: Procedimientos almacenados y triggers
   Proyecto: AlojaDatos (hoteles / habitaciones / reservas)
   Motor: PostgreSQL 16 (PL/pgSQL)

   Requiere haber ejecutado 01_create.sql (incluye la tabla historial_estado).

   CONTENIDO (en este orden)
     - Vista v_reservas_detalle e índices comentados (R6, R7).
     - Caso de uso principal: sp_reservar_y_pagar (R8). Se define aquí al
       principio pero llama a sp_registrar_reserva y sp_registrar_pago, que
       se crean más abajo: PL/pgSQL resuelve esas llamadas al EJECUTAR, no al
       crear el procedimiento, así que el orden no importa.
     - Funciones de apoyo, los 5 casos de uso y los 2 triggers.

   ORDEN DE EJECUCIÓN: 01_create.sql -> 02_datos.sql -> 03_procedimientos_triggers.sql
   (el 02 va antes: los triggers de historial rechazan INSERT sin usuario).

   CASOS DE USO IMPLEMENTADOS
     CU-0  R8     sp_reservar_y_pagar      CASO PRINCIPAL: reservar y pagar en una
                                            sola transacción
     CU-1  RF-01  sp_registrar_reserva      Reservar verificando disponibilidad
     CU-2  RF-02  sp_registrar_pago         Pagar y confirmar la reserva
     CU-3  RF-03  sp_cancelar_reserva       Cancelar con penalidad (+ RF-09
                  sp_generar_reembolso      reembolso en la misma transacción)
     CU-4  RF-07  sp_liquidar_comision      Comisión al anfitrión por reserva
                                            finalizada
     CU-5  RF-08  sp_bloquear_fechas        Bloquear fechas de una habitación
     TR-1  RF-05  trg_resena_validar        BEFORE: rechaza reseñas inválidas
     TR-2  RF-11  trg_*_historial_*         AFTER: audita cambios de estado
                                            en historial_estado

   ESTADOS (coinciden con los CHECK de 01_create.sql)
     reserva : Pendiente, Confirmada, Cancelada, Finalizada
     pago    : Pendiente, Pagado, Reembolsado, Fallido
     hotel   : Activo, Inactivo, Suspendido
     habitacion: Disponible, Ocupada, Mantenimiento

   SUPUESTOS
   - fecha_fin de la reserva es el día de salida (no se cobra esa noche).
     Las fechas de tarifa y de bloqueo_calendario son inclusivas.
   - No hay tabla de políticas de cancelación: se implementa en
     fn_porcentaje_penalidad() (ver RF-03).
   - historial_estado.usuario_id es NOT NULL (RN-16): el usuario responsable
     se informa con set_config('app.usuario_id', '<id>', true). Los
     procedimientos lo hacen solos; para un UPDATE manual de estado hay que
     hacerlo antes, dentro de la misma transacción:
         BEGIN;
         SELECT set_config('app.usuario_id', '5', true);
         UPDATE reserva SET estado = 'Finalizada' WHERE id = 1;
         COMMIT;
   ===================================================================== */


/* ---- VISTA E ÍNDICES ---- */
-- ---------------------------------------------------------------------
-- VISTA: v_reservas_detalle
-- Una fila por habitación reservada. Junta reserva, huésped, hotel,
-- habitación y estado del último pago para no repetir cinco JOINs en la API.
-- La usa el endpoint GET /reservas/detalle y la interfaz.
-- El estado del pago es una subconsulta en el SELECT: toma el pago más
-- reciente de la reserva (puede haber uno 'Fallido' y luego uno 'Pagado').
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_reservas_detalle AS
SELECT r.id                                AS reserva_id,
       u.nombre                            AS huesped,
       h.id                                AS hotel_id,
       h.nombre                            AS hotel,
       h.ciudad                            AS ciudad,
       i.numero_habitacion                 AS numero_habitacion,
       hab.tipo                            AS tipo_habitacion,
       r.fecha_inicio                      AS fecha_inicio,
       r.fecha_fin                         AS fecha_fin,
       (r.fecha_fin - r.fecha_inicio)      AS noches,
       i.subtotal                          AS subtotal,
       r.estado                            AS estado_reserva,
       (SELECT p.estado
          FROM pago p
         WHERE p.reserva_id = r.id
         ORDER BY p.id DESC
         LIMIT 1)                          AS estado_pago
FROM reserva r
JOIN usuario    u   ON u.id = r.huesped_id
JOIN incluye    i   ON i.reserva_id = r.id
JOIN habitacion hab ON hab.hotel_id = i.hotel_id
                   AND hab.numero_habitacion = i.numero_habitacion
JOIN hotel      h   ON h.id = i.hotel_id;

-- ---------------------------------------------------------------------
-- ÍNDICES (las PK y los UNIQUE ya crean su propio índice; estos cubren
-- las consultas frecuentes que no tienen ninguno)
-- ---------------------------------------------------------------------

-- Búsqueda de disponibilidad: sp_registrar_reserva y el endpoint de
-- habitaciones disponibles filtran reservas por estado y rango de fechas.
CREATE INDEX IF NOT EXISTS idx_reserva_estado_fechas
    ON reserva (estado, fecha_inicio, fecha_fin);

-- La PK de incluye empieza por reserva_id; buscar "qué reservas tiene esta
-- habitación" (cruce de fechas) necesita un índice que empiece por
-- (hotel_id, numero_habitacion). También acelera el borrado/FK de habitacion.
CREATE INDEX IF NOT EXISTS idx_incluye_habitacion
    ON incluye (hotel_id, numero_habitacion);

-- Búsqueda de hoteles por ciudad, la búsqueda más común del huésped.
CREATE INDEX IF NOT EXISTS idx_hotel_ciudad
    ON hotel (ciudad);

-- Último pago de una reserva (subconsulta de la vista) y verificación de
-- pagos previos en sp_registrar_pago: filtran pago por reserva_id.
CREATE INDEX IF NOT EXISTS idx_pago_reserva
    ON pago (reserva_id);


/* ---- CASO PRINCIPAL ---- */
CREATE OR REPLACE PROCEDURE sp_reservar_y_pagar(
    p_huesped_id         INT,
    p_hotel_id           INT,
    p_numero_habitacion  INT,
    p_fecha_inicio       DATE,
    p_fecha_fin          DATE,
    p_numero_huespedes   INT,
    p_metodo_pago_id     INT,
    INOUT p_reserva_id   INT DEFAULT NULL,
    INOUT p_pago_id      INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_total NUMERIC(12,2);
BEGIN
    -- Paso 1: reserva (valida disponibilidad y bloquea la habitación)
    CALL sp_registrar_reserva(p_huesped_id, p_hotel_id, p_numero_habitacion,
                              p_fecha_inicio, p_fecha_fin, p_numero_huespedes,
                              p_reserva_id);

    -- Total que se cobra: la suma de subtotales recién calculada
    v_total := fn_total_reserva(p_reserva_id);

    -- Paso 2: pago (puede fallar: método inactivo o inexistente)
    CALL sp_registrar_pago(p_reserva_id, p_metodo_pago_id, v_total, p_pago_id);
END;
$$;


/* ---------------------------------------------------------------------
   0. FUNCIONES DE APOYO
   --------------------------------------------------------------------- */

-- Precio de una noche: tarifa especial vigente o, si no hay, el precio base
CREATE OR REPLACE FUNCTION fn_precio_noche(
    p_hotel_id INT, p_numero_habitacion INT, p_fecha DATE
) RETURNS NUMERIC
LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_precio NUMERIC;
BEGIN
    SELECT t.precio_noche INTO v_precio
    FROM tarifa t
    WHERE t.hotel_id = p_hotel_id
      AND t.numero_habitacion = p_numero_habitacion
      AND p_fecha BETWEEN t.fecha_inicio AND t.fecha_fin
    ORDER BY t.fecha_inicio DESC
    LIMIT 1;

    IF v_precio IS NULL THEN
        SELECT h.precio_base INTO v_precio
        FROM habitacion h
        WHERE h.hotel_id = p_hotel_id AND h.numero_habitacion = p_numero_habitacion;
    END IF;

    RETURN v_precio;
END;
$$;

-- Total de una reserva (atributo derivado: suma de subtotales)
CREATE OR REPLACE FUNCTION fn_total_reserva(p_reserva_id INT)
RETURNS NUMERIC
LANGUAGE sql STABLE AS $$
    SELECT COALESCE(SUM(subtotal), 0) FROM incluye WHERE reserva_id = p_reserva_id;
$$;

-- Política de cancelación según días de anticipación a la fecha de inicio
--   7 días o más -> 0 %  |  3 a 6 días -> 50 %  |  menos de 3 días -> 100 %
CREATE OR REPLACE FUNCTION fn_porcentaje_penalidad(p_dias_anticipacion INT)
RETURNS NUMERIC
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
             WHEN p_dias_anticipacion >= 7 THEN 0
             WHEN p_dias_anticipacion >= 3 THEN 50
             ELSE 100
           END::NUMERIC;
$$;

-- Registra el usuario responsable para el trigger de auditoría (solo esta
-- transacción). Si ya hay uno definido por la aplicación, se respeta.
CREATE OR REPLACE FUNCTION fn_definir_actor(p_usuario_id INT, p_forzar BOOLEAN DEFAULT TRUE)
RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    IF p_forzar OR NULLIF(current_setting('app.usuario_id', true), '') IS NULL THEN
        PERFORM set_config('app.usuario_id', p_usuario_id::TEXT, true);
    END IF;
END;
$$;


/* =====================================================================
   CU-1  RF-01  Registrar reserva verificando disponibilidad (atómico)
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-01
   - Descripción:  Registrar la reserva de una habitación verificando la
                   disponibilidad de fechas en una sola operación atómica.
   - Actor:        Huésped
   - Prioridad:    Alta
   - Técnica:      Procedimiento almacenado (sp_registrar_reserva)
   - Entradas:     huésped, hotel, número de habitación, fecha inicio,
                   fecha fin, número de huéspedes
   - Salida:       p_reserva_id
   - Validaciones: fechas coherentes y futuras, huésped existente y activo,
                   hotel activo, habitación disponible, capacidad suficiente,
                   sin cruce con otras reservas ni con bloqueos.
   - Concurrencia: SELECT ... FOR UPDATE sobre la habitación (READ
                   COMMITTED) serializa reservas simultáneas de la misma
                   habitación.
   - Errores:      RAISE EXCEPTION con mensaje descriptivo (revierte todo).
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_registrar_reserva(
    p_huesped_id         INT,
    p_hotel_id           INT,
    p_numero_habitacion  INT,
    p_fecha_inicio       DATE,
    p_fecha_fin          DATE,
    p_numero_huespedes   INT,
    INOUT p_reserva_id   INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado_huesped VARCHAR;
    v_estado_hotel   VARCHAR;
    v_estado_hab     VARCHAR;
    v_capacidad      INT;
    v_subtotal       NUMERIC(12,2);
BEGIN
    IF p_fecha_inicio IS NULL OR p_fecha_fin IS NULL THEN
        RAISE EXCEPTION 'Las fechas de inicio y fin son obligatorias';
    END IF;
    IF p_fecha_fin <= p_fecha_inicio THEN
        RAISE EXCEPTION 'La fecha de fin (%) debe ser posterior a la fecha de inicio (%)',
            p_fecha_fin, p_fecha_inicio;
    END IF;
    IF p_fecha_inicio < CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de inicio (%) no puede estar en el pasado', p_fecha_inicio;
    END IF;
    IF p_numero_huespedes IS NULL OR p_numero_huespedes < 1 THEN
        RAISE EXCEPTION 'El número de huéspedes debe ser al menos 1';
    END IF;

    SELECT u.estado INTO v_estado_huesped
    FROM huesped h JOIN usuario u ON u.id = h.usuario_id
    WHERE h.usuario_id = p_huesped_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El huésped % no existe', p_huesped_id;
    END IF;
    IF v_estado_huesped <> 'Activo' THEN
        RAISE EXCEPTION 'El huésped % no está activo (estado: %)', p_huesped_id, v_estado_huesped;
    END IF;

    SELECT estado INTO v_estado_hotel FROM hotel WHERE id = p_hotel_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El hotel % no existe', p_hotel_id;
    END IF;
    IF v_estado_hotel <> 'Activo' THEN
        RAISE EXCEPTION 'El hotel % no está activo (estado: %)', p_hotel_id, v_estado_hotel;
    END IF;

    -- Bloqueo de la fila de la habitación: evita reservas simultáneas
    SELECT estado, capacidad INTO v_estado_hab, v_capacidad
    FROM habitacion
    WHERE hotel_id = p_hotel_id AND numero_habitacion = p_numero_habitacion
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La habitación % del hotel % no existe', p_numero_habitacion, p_hotel_id;
    END IF;
    IF v_estado_hab <> 'Disponible' THEN
        RAISE EXCEPTION 'La habitación % del hotel % no está disponible (estado: %)',
            p_numero_habitacion, p_hotel_id, v_estado_hab;
    END IF;
    IF p_numero_huespedes > v_capacidad THEN
        RAISE EXCEPTION 'La habitación % admite máximo % huéspedes y se solicitaron %',
            p_numero_habitacion, v_capacidad, p_numero_huespedes;
    END IF;

    -- Cruce con otras reservas activas
    IF EXISTS (
        SELECT 1
        FROM incluye i
        JOIN reserva r ON r.id = i.reserva_id
        WHERE i.hotel_id = p_hotel_id
          AND i.numero_habitacion = p_numero_habitacion
          AND r.estado IN ('Pendiente', 'Confirmada')
          AND r.fecha_inicio < p_fecha_fin
          AND r.fecha_fin    > p_fecha_inicio
    ) THEN
        RAISE EXCEPTION 'La habitación % del hotel % ya está reservada entre % y %',
            p_numero_habitacion, p_hotel_id, p_fecha_inicio, p_fecha_fin;
    END IF;

    -- Cruce con bloqueos del calendario (fechas inclusivas)
    IF EXISTS (
        SELECT 1
        FROM bloqueo_calendario b
        WHERE b.hotel_id = p_hotel_id
          AND b.numero_habitacion = p_numero_habitacion
          AND b.fecha_inicio < p_fecha_fin
          AND b.fecha_fin   >= p_fecha_inicio
    ) THEN
        RAISE EXCEPTION 'La habitación % del hotel % tiene fechas bloqueadas entre % y %',
            p_numero_habitacion, p_hotel_id, p_fecha_inicio, p_fecha_fin;
    END IF;

    -- Subtotal: suma del precio de cada noche (tarifa especial o precio base)
    SELECT SUM(fn_precio_noche(p_hotel_id, p_numero_habitacion, d::DATE))
    INTO v_subtotal
    FROM generate_series(p_fecha_inicio::TIMESTAMP,
                         (p_fecha_fin - 1)::TIMESTAMP,
                         INTERVAL '1 day') AS d;

    PERFORM fn_definir_actor(p_huesped_id);   -- para historial_estado (RN-16)

    INSERT INTO reserva (huesped_id, fecha_inicio, fecha_fin, estado)
    VALUES (p_huesped_id, p_fecha_inicio, p_fecha_fin, 'Pendiente')
    RETURNING id INTO p_reserva_id;

    INSERT INTO incluye (reserva_id, hotel_id, numero_habitacion, subtotal, numero_huespedes)
    VALUES (p_reserva_id, p_hotel_id, p_numero_habitacion, v_subtotal, p_numero_huespedes);
END;
$$;


/* =====================================================================
   CU-2  RF-02  Registrar pago y confirmar la reserva
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-02
   - Descripción:  Registrar el pago de una reserva y pasar la reserva a
                   'Confirmada' en la misma transacción.
   - Actor:        Sistema de Cobros (en nombre del huésped)
   - Prioridad:    Alta
   - Técnica:      Procedimiento almacenado (sp_registrar_pago)
   - Entradas:     reserva, método de pago, monto
   - Salida:       p_pago_id
   - Validaciones: reserva existente y 'Pendiente', método de pago activo,
                   sin pago previo 'Pagado', monto igual al total.
   - Concurrencia: FOR UPDATE sobre la reserva evita doble pago.
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_registrar_pago(
    p_reserva_id      INT,
    p_metodo_pago_id  INT,
    p_monto           NUMERIC,
    INOUT p_pago_id   INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado_reserva VARCHAR;
    v_huesped        INT;
    v_activo         BOOLEAN;
    v_total          NUMERIC(12,2);
BEGIN
    SELECT estado, huesped_id INTO v_estado_reserva, v_huesped
    FROM reserva WHERE id = p_reserva_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva_id;
    END IF;
    IF v_estado_reserva <> 'Pendiente' THEN
        RAISE EXCEPTION 'La reserva % no admite pagos: su estado es "%" y debe ser "Pendiente"',
            p_reserva_id, v_estado_reserva;
    END IF;

    SELECT activo INTO v_activo FROM metodo_pago WHERE id = p_metodo_pago_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El método de pago % no existe', p_metodo_pago_id;
    END IF;
    IF NOT v_activo THEN
        RAISE EXCEPTION 'El método de pago % está inactivo', p_metodo_pago_id;
    END IF;

    IF EXISTS (SELECT 1 FROM pago WHERE reserva_id = p_reserva_id AND estado = 'Pagado') THEN
        RAISE EXCEPTION 'La reserva % ya tiene un pago registrado como "Pagado"', p_reserva_id;
    END IF;

    v_total := fn_total_reserva(p_reserva_id);
    IF v_total <= 0 THEN
        RAISE EXCEPTION 'La reserva % no tiene un total a pagar', p_reserva_id;
    END IF;
    IF p_monto IS NULL OR p_monto <> v_total THEN
        RAISE EXCEPTION 'El monto % no coincide con el total de la reserva %: se esperaba %',
            p_monto, p_reserva_id, v_total;
    END IF;

    PERFORM fn_definir_actor(v_huesped, FALSE);   -- respeta el actor ya definido

    INSERT INTO pago (metodo_pago_id, reserva_id, monto, fecha_pago, estado)
    VALUES (p_metodo_pago_id, p_reserva_id, p_monto, CURRENT_DATE, 'Pagado')
    RETURNING id INTO p_pago_id;

    UPDATE reserva SET estado = 'Confirmada' WHERE id = p_reserva_id;
END;
$$;


/* =====================================================================
   RF-09  Generar reembolso (lo usa CU-3; se define antes)
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-09
   - Descripción:  Generar la transacción de reembolso al huésped tras una
                   cancelación válida y marcar el pago como 'Reembolsado'.
   - Actor:        Sistema de Cobros
   - Técnica:      Procedimiento almacenado (sp_generar_reembolso)
   - Entradas:     pago, monto a reembolsar
   - Salida:       p_reembolso_id
   - Validaciones: pago existente y 'Pagado', reserva 'Cancelada', sin
                   reembolso previo, 0 < monto <= monto pagado.
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_generar_reembolso(
    p_pago_id            INT,
    p_monto              NUMERIC,
    INOUT p_reembolso_id INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_monto_pago     NUMERIC(12,2);
    v_estado_pago    VARCHAR;
    v_estado_reserva VARCHAR;
    v_huesped        INT;
BEGIN
    SELECT p.monto, p.estado, r.estado, r.huesped_id
    INTO v_monto_pago, v_estado_pago, v_estado_reserva, v_huesped
    FROM pago p
    JOIN reserva r ON r.id = p.reserva_id
    WHERE p.id = p_pago_id
    FOR UPDATE OF p;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El pago % no existe', p_pago_id;
    END IF;
    IF v_estado_reserva <> 'Cancelada' THEN
        RAISE EXCEPTION 'No se puede reembolsar el pago %: la reserva está "%" y debe estar "Cancelada"',
            p_pago_id, v_estado_reserva;
    END IF;
    IF v_estado_pago <> 'Pagado' THEN
        RAISE EXCEPTION 'El pago % no es reembolsable: su estado es "%"', p_pago_id, v_estado_pago;
    END IF;
    IF EXISTS (SELECT 1 FROM reembolso WHERE pago_id = p_pago_id) THEN
        RAISE EXCEPTION 'El pago % ya fue reembolsado', p_pago_id;
    END IF;
    IF p_monto IS NULL OR p_monto <= 0 THEN
        RAISE EXCEPTION 'El monto del reembolso debe ser mayor que cero';
    END IF;
    IF p_monto > v_monto_pago THEN
        RAISE EXCEPTION 'El reembolso (%) supera el monto pagado (%) del pago %',
            p_monto, v_monto_pago, p_pago_id;
    END IF;

    PERFORM fn_definir_actor(v_huesped, FALSE);

    INSERT INTO reembolso (pago_id, monto, fecha_reembolso)
    VALUES (p_pago_id, p_monto, CURRENT_DATE)
    RETURNING id INTO p_reembolso_id;

    UPDATE pago SET estado = 'Reembolsado' WHERE id = p_pago_id;
END;
$$;


/* =====================================================================
   CU-3  RF-03  Cancelar reserva calculando la penalidad
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-03
   - Descripción:  Cancelar una reserva calculando la penalidad según la
                   política y, si estaba pagada, generar el reembolso por
                   (pagado - penalidad) en la misma transacción.
   - Actor:        Huésped
   - Prioridad:    Alta
   - Técnica:      Procedimiento almacenado (sp_cancelar_reserva)
   - Entradas:     reserva, huésped que cancela
   - Salidas:      p_penalidad, p_monto_reembolso
   - Validaciones: reserva existente, del huésped, 'Pendiente' o
                   'Confirmada', aún no iniciada.
   - Política:     >= 7 días: 0 % | 3-6 días: 50 % | < 3 días: 100 %
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_cancelar_reserva(
    p_reserva_id            INT,
    p_huesped_id            INT,
    INOUT p_penalidad       NUMERIC DEFAULT NULL,
    INOUT p_monto_reembolso NUMERIC DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_huesped      INT;
    v_estado       VARCHAR;
    v_inicio       DATE;
    v_pct          NUMERIC;
    v_total        NUMERIC(12,2);
    v_pago_id      INT;
    v_monto_pagado NUMERIC(12,2);
    v_reembolso_id INT;
BEGIN
    SELECT huesped_id, estado, fecha_inicio
    INTO v_huesped, v_estado, v_inicio
    FROM reserva WHERE id = p_reserva_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva_id;
    END IF;
    IF v_huesped <> p_huesped_id THEN
        RAISE EXCEPTION 'La reserva % no pertenece al huésped %', p_reserva_id, p_huesped_id;
    END IF;
    IF v_estado NOT IN ('Pendiente', 'Confirmada') THEN
        RAISE EXCEPTION 'La reserva % no se puede cancelar: su estado es "%"', p_reserva_id, v_estado;
    END IF;
    IF v_inicio <= CURRENT_DATE THEN
        RAISE EXCEPTION 'La reserva % ya inició (%) y no se puede cancelar', p_reserva_id, v_inicio;
    END IF;

    v_pct             := fn_porcentaje_penalidad(v_inicio - CURRENT_DATE);
    v_total           := fn_total_reserva(p_reserva_id);
    p_penalidad       := ROUND(v_total * v_pct / 100, 2);
    p_monto_reembolso := 0;

    PERFORM fn_definir_actor(p_huesped_id);

    UPDATE reserva SET estado = 'Cancelada' WHERE id = p_reserva_id;

    SELECT id, monto INTO v_pago_id, v_monto_pagado
    FROM pago
    WHERE reserva_id = p_reserva_id AND estado = 'Pagado'
    LIMIT 1;

    IF v_pago_id IS NOT NULL THEN
        p_monto_reembolso := GREATEST(v_monto_pagado - p_penalidad, 0);
        IF p_monto_reembolso > 0 THEN
            CALL sp_generar_reembolso(v_pago_id, p_monto_reembolso, v_reembolso_id);
        END IF;
    END IF;
END;
$$;


/* =====================================================================
   CU-4  RF-07  Liquidar comisión por reserva finalizada
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-07
   - Descripción:  Liquidar la comisión cobrada al anfitrión por cada
                   reserva finalizada (opción A: el cobro va en la app).
   - Actor:        Sistema de Cobros
   - Prioridad:    Alta
   - Técnica:      Procedimiento almacenado (sp_liquidar_comision y
                   sp_liquidar_comisiones_pendientes)
   - Entradas:     reserva, porcentaje (por defecto 10 %)
   - Salida:       p_comision_id
   - Validaciones: reserva 'Finalizada', sin comisión previa (RN: una
                   comisión por reserva, también UNIQUE en el DDL),
                   0 < porcentaje <= 100, total > 0.
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_liquidar_comision(
    p_reserva_id         INT,
    p_porcentaje         NUMERIC DEFAULT 10,
    INOUT p_comision_id  INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado VARCHAR;
    v_total  NUMERIC(12,2);
BEGIN
    SELECT estado INTO v_estado FROM reserva WHERE id = p_reserva_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva_id;
    END IF;
    IF v_estado <> 'Finalizada' THEN
        RAISE EXCEPTION 'No se puede liquidar la comisión de la reserva %: su estado es "%" y debe ser "Finalizada"',
            p_reserva_id, v_estado;
    END IF;
    IF EXISTS (SELECT 1 FROM comision WHERE reserva_id = p_reserva_id) THEN
        RAISE EXCEPTION 'La reserva % ya tiene su comisión liquidada', p_reserva_id;
    END IF;
    IF p_porcentaje IS NULL OR p_porcentaje <= 0 OR p_porcentaje > 100 THEN
        RAISE EXCEPTION 'El porcentaje % no es válido: debe ser mayor que 0 y hasta 100', p_porcentaje;
    END IF;

    v_total := fn_total_reserva(p_reserva_id);
    IF v_total <= 0 THEN
        RAISE EXCEPTION 'La reserva % no tiene un total sobre el cual calcular comisión', p_reserva_id;
    END IF;

    INSERT INTO comision (reserva_id, monto, porcentaje, fecha_liquidacion)
    VALUES (p_reserva_id, ROUND(v_total * p_porcentaje / 100, 2), p_porcentaje, CURRENT_DATE)
    RETURNING id INTO p_comision_id;
END;
$$;

-- Liquidación masiva de todas las reservas finalizadas sin comisión
CREATE OR REPLACE PROCEDURE sp_liquidar_comisiones_pendientes(
    p_porcentaje             NUMERIC DEFAULT 10,
    INOUT p_total_liquidadas INT DEFAULT 0
)
LANGUAGE plpgsql AS $$
DECLARE
    v_reserva_id  INT;
    v_comision_id INT;
BEGIN
    p_total_liquidadas := 0;
    FOR v_reserva_id IN
        SELECT r.id
        FROM reserva r
        WHERE r.estado = 'Finalizada'
          AND NOT EXISTS (SELECT 1 FROM comision c WHERE c.reserva_id = r.id)
        ORDER BY r.id
    LOOP
        CALL sp_liquidar_comision(v_reserva_id, p_porcentaje, v_comision_id);
        p_total_liquidadas := p_total_liquidadas + 1;
    END LOOP;
END;
$$;


/* =====================================================================
   CU-5  RF-08  Bloquear fechas del calendario
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-08
   - Descripción:  Bloquear fechas de una habitación por mantenimiento o
                   uso personal.
   - Actor:        Anfitrión
   - Prioridad:    Media
   - Técnica:      Procedimiento almacenado (sp_bloquear_fechas)
   - Entradas:     anfitrión, hotel, habitación, fecha inicio, fecha fin
                   (inclusiva), motivo
   - Salida:       p_bloqueo_id
   - Validaciones: el hotel pertenece al anfitrión, habitación existente,
                   fechas válidas y no pasadas, motivo obligatorio, sin
                   cruce con reservas activas ni con otros bloqueos.
   - Concurrencia: FOR UPDATE sobre la habitación (mismo candado que
                   sp_registrar_reserva).
   ===================================================================== */
CREATE OR REPLACE PROCEDURE sp_bloquear_fechas(
    p_anfitrion_id        INT,
    p_hotel_id            INT,
    p_numero_habitacion   INT,
    p_fecha_inicio        DATE,
    p_fecha_fin           DATE,
    p_motivo              TEXT,
    INOUT p_bloqueo_id    INT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_anfitrion_hotel INT;
BEGIN
    SELECT anfitrion_id INTO v_anfitrion_hotel FROM hotel WHERE id = p_hotel_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El hotel % no existe', p_hotel_id;
    END IF;
    IF v_anfitrion_hotel <> p_anfitrion_id THEN
        RAISE EXCEPTION 'El hotel % no pertenece al anfitrión %', p_hotel_id, p_anfitrion_id;
    END IF;

    PERFORM 1 FROM habitacion
    WHERE hotel_id = p_hotel_id AND numero_habitacion = p_numero_habitacion
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La habitación % del hotel % no existe', p_numero_habitacion, p_hotel_id;
    END IF;

    IF p_fecha_inicio IS NULL OR p_fecha_fin IS NULL THEN
        RAISE EXCEPTION 'Las fechas de inicio y fin son obligatorias';
    END IF;
    IF p_fecha_fin < p_fecha_inicio THEN
        RAISE EXCEPTION 'La fecha de fin (%) no puede ser anterior a la de inicio (%)',
            p_fecha_fin, p_fecha_inicio;
    END IF;
    IF p_fecha_inicio < CURRENT_DATE THEN
        RAISE EXCEPTION 'No se pueden bloquear fechas pasadas (%)', p_fecha_inicio;
    END IF;
    IF p_motivo IS NULL OR btrim(p_motivo) = '' THEN
        RAISE EXCEPTION 'El motivo del bloqueo es obligatorio';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM incluye i
        JOIN reserva r ON r.id = i.reserva_id
        WHERE i.hotel_id = p_hotel_id
          AND i.numero_habitacion = p_numero_habitacion
          AND r.estado IN ('Pendiente', 'Confirmada')
          AND r.fecha_inicio <= p_fecha_fin
          AND r.fecha_fin    >  p_fecha_inicio
    ) THEN
        RAISE EXCEPTION 'Existen reservas activas en la habitación % entre % y %; no se puede bloquear',
            p_numero_habitacion, p_fecha_inicio, p_fecha_fin;
    END IF;

    IF EXISTS (
        SELECT 1 FROM bloqueo_calendario b
        WHERE b.hotel_id = p_hotel_id
          AND b.numero_habitacion = p_numero_habitacion
          AND b.fecha_inicio <= p_fecha_fin
          AND b.fecha_fin    >= p_fecha_inicio
    ) THEN
        RAISE EXCEPTION 'Ya existe un bloqueo que se cruza con el rango % a % en la habitación %',
            p_fecha_inicio, p_fecha_fin, p_numero_habitacion;
    END IF;

    INSERT INTO bloqueo_calendario (hotel_id, numero_habitacion, motivo, fecha_inicio, fecha_fin)
    VALUES (p_hotel_id, p_numero_habitacion, p_motivo, p_fecha_inicio, p_fecha_fin)
    RETURNING id INTO p_bloqueo_id;
END;
$$;


/* =====================================================================
   TR-1  RF-05  Calificar estadía solo si la reserva está 'Finalizada'
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-05
   - Descripción:  Permitir al huésped/anfitrión calificar la estadía solo
                   si la reserva está 'Finalizada'.
   - Actor:        Huésped y Anfitrión
   - Prioridad:    Media
   - Técnica:      TRIGGER BEFORE INSERT OR UPDATE (trg_resena_validar)
                   Necesario porque un CHECK no puede consultar otra tabla.
   - Regla:        Rechaza la reseña si la reserva no existe o no está
                   'Finalizada'. (tipo_autor y puntuación 1-5 ya los
                   garantizan los CHECK del DDL; no se repiten aquí.)
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_resena_validar()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_estado VARCHAR;
BEGIN
    SELECT estado INTO v_estado FROM reserva WHERE id = NEW.reserva_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe, no se puede calificar', NEW.reserva_id;
    END IF;
    IF v_estado <> 'Finalizada' THEN
        RAISE EXCEPTION 'No se puede calificar la reserva %: su estado es "%" y debe ser "Finalizada"',
            NEW.reserva_id, v_estado;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_resena_validar ON resena;
CREATE TRIGGER trg_resena_validar
    BEFORE INSERT OR UPDATE ON resena
    FOR EACH ROW EXECUTE FUNCTION fn_resena_validar();


/* =====================================================================
   TR-2  RF-11  Auditoría automática de cambios de estado
   ---------------------------------------------------------------------
   FICHA
   - ID:           RF-11
   - Descripción:  Registrar automáticamente cualquier cambio de estado de
                   una reserva o de un pago en historial_estado (RN-16).
   - Actor:        Administrador del Sistema
   - Prioridad:    Media
   - Técnica:      TRIGGER AFTER INSERT y AFTER UPDATE OF estado
                   (trg_reserva_historial_*, trg_pago_historial_*)
   - Efecto:       Inserta en historial_estado (reserva_id o pago_id,
                   estado anterior, estado nuevo, usuario, fecha y hora).
   - Usuario:      Se toma de la variable de sesión app.usuario_id. Como
                   historial_estado.usuario_id es NOT NULL, si no está
                   definida el trigger rechaza el cambio (no hay cambios
                   de estado sin responsable).
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_historial_estado()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    v_usuario INT := NULLIF(current_setting('app.usuario_id', true), '')::INT;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'No se definió el usuario responsable del cambio de estado '
                        '(use set_config(''app.usuario_id'', ''<id>'', true))';
    END IF;

    INSERT INTO historial_estado (usuario_id, reserva_id, pago_id, estado_anterior, estado_nuevo)
    VALUES (
        v_usuario,
        CASE WHEN TG_TABLE_NAME = 'reserva' THEN NEW.id END,
        CASE WHEN TG_TABLE_NAME = 'pago'    THEN NEW.id END,
        CASE WHEN TG_OP = 'UPDATE' THEN OLD.estado END,
        NEW.estado
    );
    RETURN NULL;  -- trigger AFTER: el valor de retorno se ignora
END;
$$;

DROP TRIGGER IF EXISTS trg_reserva_historial_ins ON reserva;
CREATE TRIGGER trg_reserva_historial_ins
    AFTER INSERT ON reserva
    FOR EACH ROW EXECUTE FUNCTION fn_historial_estado();

DROP TRIGGER IF EXISTS trg_reserva_historial_upd ON reserva;
CREATE TRIGGER trg_reserva_historial_upd
    AFTER UPDATE OF estado ON reserva
    FOR EACH ROW
    WHEN (OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION fn_historial_estado();

DROP TRIGGER IF EXISTS trg_pago_historial_ins ON pago;
CREATE TRIGGER trg_pago_historial_ins
    AFTER INSERT ON pago
    FOR EACH ROW EXECUTE FUNCTION fn_historial_estado();

DROP TRIGGER IF EXISTS trg_pago_historial_upd ON pago;
CREATE TRIGGER trg_pago_historial_upd
    AFTER UPDATE OF estado ON pago
    FOR EACH ROW
    WHEN (OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION fn_historial_estado();