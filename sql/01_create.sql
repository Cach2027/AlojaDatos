-- =====================================================
-- BASE DE DATOS: ALOJAMIENTO
-- Sistema de reservas de hoteles y habitaciones
-- PostgreSQL
-- =====================================================

BEGIN;

-- =====================================================
-- 0. BORRADO DE TABLAS
-- =====================================================
DROP TABLE IF EXISTS historial_estado CASCADE;
DROP TABLE IF EXISTS comision CASCADE;
DROP TABLE IF EXISTS ticket CASCADE;
DROP TABLE IF EXISTS reembolso CASCADE;
DROP TABLE IF EXISTS pago CASCADE;
DROP TABLE IF EXISTS resena CASCADE;
DROP TABLE IF EXISTS comodidades_habitacion CASCADE;
DROP TABLE IF EXISTS comodidades CASCADE;
DROP TABLE IF EXISTS incluye CASCADE;
DROP TABLE IF EXISTS reserva CASCADE;
DROP TABLE IF EXISTS bloqueo_calendario CASCADE;
DROP TABLE IF EXISTS tarifa CASCADE;
DROP TABLE IF EXISTS habitacion CASCADE;
DROP TABLE IF EXISTS hotel CASCADE;
DROP TABLE IF EXISTS soporte CASCADE;
DROP TABLE IF EXISTS inspector CASCADE;
DROP TABLE IF EXISTS administrador CASCADE;
DROP TABLE IF EXISTS anfitrion CASCADE;
DROP TABLE IF EXISTS huesped CASCADE;
DROP TABLE IF EXISTS usuario CASCADE;
DROP TABLE IF EXISTS metodo_pago CASCADE;

-- =====================================================
-- 1. METODOS DE PAGO
-- =====================================================

CREATE TABLE metodo_pago (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    descripcion TEXT
);

-- =====================================================
-- 2. USUARIOS
-- =====================================================

CREATE TABLE usuario (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, --RN-03
    nombre VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE, --RN-02
    contrasena VARCHAR(255) NOT NULL,
    estado VARCHAR(30) NOT NULL DEFAULT 'Activo', --RN-06

    CHECK (estado IN ('Activo', 'Inactivo', 'Suspendido'))
);

-- =====================================================
-- 3. ESPECIALIZACION DE USUARIO (exclusiva y parcial)
-- =====================================================

CREATE TABLE huesped (
    usuario_id INT PRIMARY KEY,
    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE CASCADE
);

CREATE TABLE anfitrion (
    usuario_id INT PRIMARY KEY,
    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE CASCADE
);

CREATE TABLE administrador (
    usuario_id INT PRIMARY KEY,
    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE CASCADE
);

CREATE TABLE inspector (
    usuario_id INT PRIMARY KEY,
    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE CASCADE
);

CREATE TABLE soporte (
    usuario_id INT PRIMARY KEY,
    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE CASCADE
);

-- =====================================================
-- 4. HOTEL
-- =====================================================

CREATE TABLE hotel (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, --RN-01
    anfitrion_id INT NOT NULL, --RN-03
    inspector_id INT, -- opcional: se asigna al certificar
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    direccion VARCHAR(255),
    ciudad VARCHAR(100),
    estado VARCHAR(30) NOT NULL DEFAULT 'Activo', --RN-05
    certificado VARCHAR(150),

    FOREIGN KEY (anfitrion_id)
        REFERENCES anfitrion(usuario_id)
        ON DELETE RESTRICT, --RN-06

    FOREIGN KEY (inspector_id)
        REFERENCES inspector(usuario_id)
        ON DELETE RESTRICT, --RN-06

    CHECK (estado IN ('Activo', 'Inactivo', 'Suspendido')) --RN-05
);

-- =====================================================
-- 5. HABITACIONES
-- Entidad debil: PK compuesta
-- =====================================================

CREATE TABLE habitacion (
    hotel_id INT NOT NULL, --RN-01
    numero_habitacion INT NOT NULL,
    estado VARCHAR(30) NOT NULL DEFAULT 'Disponible',
    tipo VARCHAR(50),
    capacidad INT NOT NULL,
    precio_base DECIMAL(12,2) NOT NULL,

    PRIMARY KEY (hotel_id, numero_habitacion),

    FOREIGN KEY (hotel_id)
        REFERENCES hotel(id)
        ON DELETE CASCADE,

    CHECK (estado IN ('Disponible', 'Ocupada', 'Mantenimiento')),
    CHECK (capacidad > 0), --RN-04
    CHECK (precio_base > 0), --RN-04
    CHECK (numero_habitacion >= 0) --RN-04
);

-- =====================================================
-- 6. TARIFAS
-- =====================================================

CREATE TABLE tarifa (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id INT NOT NULL,
    numero_habitacion INT NOT NULL,
    precio_noche DECIMAL(12,2) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,

    FOREIGN KEY (hotel_id, numero_habitacion)
        REFERENCES habitacion(hotel_id, numero_habitacion)
        ON DELETE CASCADE,

    CHECK (precio_noche >= 0),
    CHECK (fecha_fin >= fecha_inicio)
);

-- =====================================================
-- 7. BLOQUEO DE CALENDARIO
-- =====================================================

CREATE TABLE bloqueo_calendario (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id INT NOT NULL,
    numero_habitacion INT NOT NULL,
    motivo TEXT,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,

    FOREIGN KEY (hotel_id, numero_habitacion)
        REFERENCES habitacion(hotel_id, numero_habitacion)
        ON DELETE CASCADE,

    CHECK (fecha_fin >= fecha_inicio)
);

-- =====================================================
-- 8. RESERVAS
-- =====================================================

CREATE TABLE reserva (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, --RN-01
    huesped_id INT NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    estado VARCHAR(30) NOT NULL DEFAULT 'Pendiente', --RN-10

    FOREIGN KEY (huesped_id)
        REFERENCES huesped(usuario_id)
        ON DELETE RESTRICT, --RN-06

    CHECK (fecha_fin > fecha_inicio), --RN-07
    CHECK (estado IN ('Pendiente', 'Confirmada', 'Cancelada', 'Finalizada')) --RN-10
);

-- =====================================================
-- 9. INCLUYE
-- Relacion entre reserva y habitacion
-- =====================================================

CREATE TABLE incluye (
    reserva_id INT NOT NULL, --RN-01
    hotel_id INT NOT NULL,
    numero_habitacion INT NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    numero_huespedes INT NOT NULL,

    PRIMARY KEY (reserva_id, hotel_id, numero_habitacion),

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE CASCADE,

    FOREIGN KEY (hotel_id, numero_habitacion)
        REFERENCES habitacion(hotel_id, numero_habitacion)
        ON DELETE RESTRICT,

    CHECK (subtotal >= 0),
    CHECK (numero_huespedes > 0)
);

-- =====================================================
-- 10. COMODIDADES
-- =====================================================

CREATE TABLE comodidades (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    descripcion TEXT NOT NULL
);

-- =====================================================
-- 11. COMODIDADES DE HABITACIONES
-- Relacion muchos a muchos
-- =====================================================

CREATE TABLE comodidades_habitacion (
    hotel_id INT NOT NULL,
    numero_habitacion INT NOT NULL,
    comodidad_id INT NOT NULL,

    PRIMARY KEY (hotel_id, numero_habitacion, comodidad_id),

    FOREIGN KEY (hotel_id, numero_habitacion)
        REFERENCES habitacion(hotel_id, numero_habitacion)
        ON DELETE CASCADE,

    FOREIGN KEY (comodidad_id)
        REFERENCES comodidades(id)
        ON DELETE CASCADE
);

-- =====================================================
-- 12. RESENAS
-- Entidad debil: PK compuesta
-- =====================================================

CREATE TABLE resena (
    reserva_id INT NOT NULL,
    tipo_autor VARCHAR(50) NOT NULL,
    puntuacion INT NOT NULL,
    fecha DATE,
    comentario TEXT,

    PRIMARY KEY (reserva_id, tipo_autor),

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE CASCADE,

    CHECK (tipo_autor IN ('Huesped', 'Anfitrion')),
    CHECK (puntuacion BETWEEN 1 AND 5)
);

-- =====================================================
-- 13. PAGOS
-- =====================================================

CREATE TABLE pago (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, --RN-01
    metodo_pago_id INT NOT NULL,
    reserva_id INT NOT NULL,
    monto DECIMAL(12,2) NOT NULL,
    fecha_pago DATE,
    estado VARCHAR(30) NOT NULL DEFAULT 'Pendiente',

    FOREIGN KEY (metodo_pago_id)
        REFERENCES metodo_pago(id)
        ON DELETE RESTRICT,

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE RESTRICT, --RN-06

    CHECK (monto > 0),
    CHECK (estado IN ('Pendiente', 'Pagado', 'Reembolsado', 'Fallido'))
);

-- =====================================================
-- 14. REEMBOLSOS
-- =====================================================

CREATE TABLE reembolso (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pago_id INT NOT NULL UNIQUE,
    monto DECIMAL(12,2) NOT NULL,
    fecha_reembolso DATE NOT NULL,

    FOREIGN KEY (pago_id)
        REFERENCES pago(id)
        ON DELETE RESTRICT,

    CHECK (monto > 0)
);

-- =====================================================
-- 15. TICKETS
-- =====================================================

CREATE TABLE ticket (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, --RN-01
    reserva_id INT NOT NULL,
    soporte_id INT,
    descripcion TEXT NOT NULL,
    estado VARCHAR(30) NOT NULL DEFAULT 'Abierto',
    solucion TEXT,

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE RESTRICT,

    FOREIGN KEY (soporte_id)
        REFERENCES soporte(usuario_id)
        ON DELETE RESTRICT,

    CHECK (estado IN ('Abierto', 'En proceso', 'Cerrado')),
    CHECK (estado <> 'Cerrado' OR solucion IS NOT NULL) --RN-15
);

-- =====================================================
-- 16. COMISIONES
-- Una reserva tiene como maximo una comision
-- =====================================================

CREATE TABLE comision (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reserva_id INT NOT NULL UNIQUE,
    monto DECIMAL(12,2) NOT NULL,
    porcentaje DECIMAL(5,2),
    fecha_liquidacion DATE,

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE RESTRICT,

    CHECK (monto >= 0),
    CHECK (porcentaje IS NULL OR porcentaje BETWEEN 0 AND 100)
);

-- =====================================================
-- 17. HISTORIAL DE ESTADO
-- Cambios de estado de reservas y pagos (RF-11, RN-16)
-- Cada registro pertenece a una reserva o a un pago, nunca a ambos
-- =====================================================

CREATE TABLE historial_estado (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id INT NOT NULL, -- quien hizo el cambio
    reserva_id INT,
    pago_id INT,
    estado_anterior VARCHAR(30),
    estado_nuevo VARCHAR(30) NOT NULL,
    fecha_hora TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (usuario_id)
        REFERENCES usuario(id)
        ON DELETE RESTRICT,

    FOREIGN KEY (reserva_id)
        REFERENCES reserva(id)
        ON DELETE RESTRICT,

    FOREIGN KEY (pago_id)
        REFERENCES pago(id)
        ON DELETE RESTRICT,

    CHECK (num_nonnulls(reserva_id, pago_id) = 1) --RN-16
);

COMMIT;