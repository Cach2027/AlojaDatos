-- =====================================================
-- SCRIPT DE INSERCIÓN DE DATOS Y PRUEBAS DE RESTRICCIONES
-- Sistema de reservas de hoteles y habitaciones
-- PostgreSQL
-- Orden de ejecución: 01_create.sql -> 02_datos.sql -> 03_procedimientos_triggers.sql
-- =====================================================


-- =====================================================
-- 1. METODOS DE PAGO (5 filas)
-- =====================================================
INSERT INTO metodo_pago (nombre, activo, descripcion) VALUES
('Tarjeta de Crédito', TRUE, 'Visa, Mastercard, American Express'),
('Tarjeta de Débito', TRUE, 'Tarjetas débito nacionales e internacionales'),
('Transferencia Bancaria', TRUE, 'PSE y transferencias directas bancarias'),
('PayPal', TRUE, 'Plataforma de pago digital internacional'),
('Efectivo en Hotel', TRUE, 'Pago directo al momento de realizar el check-in');

-- =====================================================
-- 2. USUARIOS (15 filas para cubrir distintos roles)
-- =====================================================
INSERT INTO usuario (nombre, email, contrasena, estado) VALUES
('Carlos Pérez', 'carlos.perez@email.com', 'hashed_pass_1', 'Activo'),
('Ana Gómez', 'ana.gomez@email.com', 'hashed_pass_2', 'Activo'),
('Luis Rodríguez', 'luis.rodriguez@email.com', 'hashed_pass_3', 'Activo'),
('María Torres', 'maria.torres@email.com', 'hashed_pass_4', 'Activo'),
('Juan Morales', 'juan.morales@email.com', 'hashed_pass_5', 'Activo'),
('Sofía Castro', 'sofia.castro@email.com', 'hashed_pass_6', 'Activo'),
('David Ramírez', 'david.ramirez@email.com', 'hashed_pass_7', 'Activo'),
('Laura Jiménez', 'laura.jimenez@email.com', 'hashed_pass_8', 'Activo'),
('Carlos Mendoza', 'carlos.mendoza@email.com', 'hashed_pass_9', 'Activo'),
('Elena Vargas', 'elena.vargas@email.com', 'hashed_pass_10', 'Activo'),
('Roberto Silva', 'roberto.silva@email.com', 'hashed_pass_11', 'Activo'),
('Camila Ortiz', 'camila.ortiz@email.com', 'hashed_pass_12', 'Activo'),
('Andrés Parra', 'andres.parra@email.com', 'hashed_pass_13', 'Activo'),
('Valentina Rojas', 'valentina.rojas@email.com', 'hashed_pass_14', 'Activo'),
('Mateo Herrera', 'mateo.herrera@email.com', 'hashed_pass_15', 'Activo');

-- =====================================================
-- 3. ESPECIALIZACIÓN DE USUARIOS
-- =====================================================
-- Anfitriones (IDs: 1, 2, 3)
INSERT INTO anfitrion (usuario_id) VALUES (1), (2), (3);

-- Huéspedes (IDs: 4, 5, 6, 7, 8, 12, 13, 14, 15)
INSERT INTO huesped (usuario_id) VALUES (4), (5), (6), (7), (8), (12), (13), (14), (15);

-- Administrador (ID: 9)
INSERT INTO administrador (usuario_id) VALUES (9);

-- Inspector (ID: 10)
INSERT INTO inspector (usuario_id) VALUES (10);

-- Soporte (ID: 11)
INSERT INTO soporte (usuario_id) VALUES (11);

-- =====================================================
-- 4. HOTEL (5 filas)
-- =====================================================
INSERT INTO hotel (anfitrion_id, inspector_id, nombre, descripcion, direccion, ciudad, estado, certificado) VALUES
(1, 10, 'Hotel Estelar Bogotá', 'Hotel de lujo ubicado en el norte de la ciudad con vista panorámica.', 'Carrera 7 # 32-10', 'Bogotá', 'Activo', 'CERT-2026-001'),
(2, 10, 'Hotel Dann Carlton Medellín', 'Exclusivo hotel en zona rosa con alta gastronomía.', 'Calle 10 # 43C-50', 'Medellín', 'Activo', 'CERT-2026-002'),
(3, 10, 'Hotel Charleston Santa Marta', 'Resort frente al mar Caribe con acceso privado a la playa.', 'Carrera 1 # 22-45', 'Santa Marta', 'Activo', 'CERT-2026-003'),
(1, NULL, 'Hotel San Fernando Plaza', 'Moderno centro de negocios y hospedaje corporativo.', 'Calle 5 Sur # 43A-35', 'Medellín', 'Activo', NULL),
(2, NULL, 'Hotel Casa Dann Cartagena', 'Estilo colonial y confort moderno en el corazón amurallado.', 'Bocagrande Carrera 3 # 8-120', 'Cartagena', 'Activo', NULL);

-- =====================================================
-- 5. HABITACIONES (5 filas)
-- =====================================================
INSERT INTO habitacion (hotel_id, numero_habitacion, estado, tipo, capacidad, precio_base) VALUES
(1, 101, 'Disponible', 'Suite Junior', 2, 250000.00),
(1, 102, 'Disponible', 'Doble Estándar', 3, 320000.00),
(2, 201, 'Disponible', 'Habitación Ejecutiva', 2, 280000.00),
(3, 301, 'Disponible', 'Vista al Mar', 4, 450000.00),
(4, 401, 'Disponible', 'Habitación Simple', 1, 180000.00);

-- =====================================================
-- 6. TARIFAS (5 filas)
-- =====================================================
INSERT INTO tarifa (hotel_id, numero_habitacion, precio_noche, fecha_inicio, fecha_fin) VALUES
(1, 101, 260000.00, '2026-01-01', '2026-06-30'),
(1, 102, 330000.00, '2026-01-01', '2026-06-30'),
(2, 201, 290000.00, '2026-01-01', '2026-06-30'),
(3, 301, 470000.00, '2026-01-01', '2026-06-30'),
(4, 401, 190000.00, '2026-01-01', '2026-06-30');

-- =====================================================
-- 7. BLOQUEO DE CALENDARIO (5 filas)
-- Fechas inclusivas
-- =====================================================
INSERT INTO bloqueo_calendario (hotel_id, numero_habitacion, motivo, fecha_inicio, fecha_fin) VALUES
(1, 101, 'Mantenimiento preventivo aire acondicionado', '2026-03-10', '2026-03-12'),
(1, 102, 'Pintura y remodelación general', '2026-04-01', '2026-04-05'),
(2, 201, 'Revisión del sistema eléctrico', '2026-02-15', '2026-02-16'),
(3, 301, 'Mantenimiento de terraza y piscina privada', '2026-05-01', '2026-05-03'),
(4, 401, 'Cambio de cerradura electrónica inteligente', '2026-01-20', '2026-01-20');

-- =====================================================
-- 8. RESERVAS (TABLA DE MAYOR MOVIMIENTO: 20 filas)
-- Estados: 1, 2, 4, 6, 7 y 11 Finalizada (tienen reseña o comisión);
-- 5, 8, 10, 13 y 14 Cancelada (tienen reembolso)
-- =====================================================
INSERT INTO reserva (huesped_id, fecha_inicio, fecha_fin, estado) VALUES
(4, '2026-03-01', '2026-03-05', 'Finalizada'),
(5, '2026-03-02', '2026-03-06', 'Finalizada'),
(6, '2026-03-10', '2026-03-15', 'Pendiente'),
(7, '2026-03-12', '2026-03-18', 'Finalizada'),
(8, '2026-03-20', '2026-03-25', 'Cancelada'),
(12, '2026-04-01', '2026-04-04', 'Finalizada'),
(13, '2026-04-06', '2026-04-10', 'Finalizada'),
(14, '2026-04-12', '2026-04-16', 'Cancelada'),
(15, '2026-04-20', '2026-04-25', 'Pendiente'),
(4, '2026-05-01', '2026-05-05', 'Cancelada'),
(5, '2026-05-06', '2026-05-10', 'Finalizada'),
(6, '2026-05-12', '2026-05-15', 'Confirmada'),
(7, '2026-05-18', '2026-05-22', 'Cancelada'),
(8, '2026-06-01', '2026-06-07', 'Cancelada'),
(12, '2026-06-10', '2026-06-14', 'Pendiente'),
(13, '2026-06-15', '2026-06-20', 'Confirmada'),
(14, '2026-07-01', '2026-07-05', 'Confirmada'),
(15, '2026-07-08', '2026-07-12', 'Pendiente'),
(4, '2026-07-15', '2026-07-20', 'Confirmada'),
(5, '2026-08-01', '2026-08-05', 'Confirmada');

-- =====================================================
-- 9. INCLUYE (20 filas asociadas a cada reserva)
-- =====================================================
INSERT INTO incluye (reserva_id, hotel_id, numero_habitacion, subtotal, numero_huespedes) VALUES
(1, 1, 101, 1000000.00, 2),
(2, 1, 102, 1280000.00, 2),
(3, 2, 201, 1400000.00, 1),
(4, 3, 301, 2700000.00, 3),
(5, 4, 401, 720000.00, 1),
(6, 1, 101, 1000000.00, 2),
(7, 1, 102, 1320000.00, 2),
(8, 2, 201, 1120000.00, 2),
(9, 3, 301, 2250000.00, 2),
(10, 4, 401, 720000.00, 1),
(11, 1, 101, 1000000.00, 2),
(12, 1, 102, 1280000.00, 3),
(13, 2, 201, 1120000.00, 1),
(14, 3, 301, 2700000.00, 4),
(15, 4, 401, 720000.00, 1),
(16, 1, 101, 1250000.00, 2),
(17, 1, 102, 1280000.00, 2),
(18, 2, 201, 1400000.00, 2),
(19, 3, 301, 2250000.00, 2),
(20, 4, 401, 720000.00, 1);

-- =====================================================
-- 10. COMODIDADES (5 filas)
-- =====================================================
INSERT INTO comodidades (descripcion) VALUES
('Wi-Fi de alta velocidad gratuito'),
('Aire acondicionado central'),
('Televisor Smart TV 4K con streaming'),
('Desayuno buffet americano incluido'),
('Estacionamiento privado vigilado');

-- =====================================================
-- 11. COMODIDADES DE HABITACIÓN (5 filas)
-- =====================================================
INSERT INTO comodidades_habitacion (hotel_id, numero_habitacion, comodidad_id) VALUES
(1, 101, 1),
(1, 101, 2),
(1, 102, 3),
(2, 201, 4),
(3, 301, 5);

-- =====================================================
-- 12. RESEÑAS (5 filas)
-- Solo de reservas Finalizadas (RF-05)
-- =====================================================
INSERT INTO resena (reserva_id, tipo_autor, puntuacion, fecha, comentario) VALUES
(2, 'Huesped', 5, '2026-03-07', 'Excelente servicio, habitaciones muy limpias y excelente vista.'),
(7, 'Huesped', 4, '2026-04-11', 'Muy buen hotel, el desayuno podría ser un poco más variado.'),
(11, 'Huesped', 5, '2026-05-11', 'Una experiencia increíble, totalmente recomendado para familias.'),
(2, 'Anfitrion', 5, '2026-03-08', 'Huésped muy respetuoso y cuidadoso con las instalaciones.'),
(7, 'Anfitrion', 4, '2026-04-12', 'Buen huésped, comunicación fluida en todo momento.');

-- =====================================================
-- 13. PAGOS (20 filas correspondientes a las reservas)
-- Reembolsado: pagos de reservas Canceladas (5, 8, 10, 13, 14)
-- =====================================================
INSERT INTO pago (metodo_pago_id, reserva_id, monto, fecha_pago, estado) VALUES
(1, 1, 1000000.00, '2026-02-28', 'Pagado'),
(2, 2, 1280000.00, '2026-03-01', 'Pagado'),
(3, 3, 1400000.00, '2026-03-05', 'Fallido'),
(1, 4, 2700000.00, '2026-03-10', 'Pagado'),
(4, 5, 720000.00, '2026-03-15', 'Reembolsado'),
(1, 6, 1000000.00, '2026-03-30', 'Pagado'),
(2, 7, 1320000.00, '2026-04-04', 'Pagado'),
(3, 8, 1120000.00, '2026-04-02', 'Reembolsado'),
(1, 9, 2250000.00, '2026-04-15', 'Pendiente'),
(5, 10, 720000.00, '2026-04-20', 'Reembolsado'),
(1, 11, 1000000.00, '2026-05-05', 'Pagado'),
(2, 12, 1280000.00, '2026-05-10', 'Pagado'),
(3, 13, 1120000.00, '2026-05-15', 'Reembolsado'),
(1, 14, 2700000.00, '2026-05-20', 'Reembolsado'),
(4, 15, 720000.00, '2026-06-05', 'Pendiente'),
(1, 16, 1250000.00, '2026-06-12', 'Pagado'),
(2, 17, 1280000.00, '2026-06-28', 'Pagado'),
(3, 18, 1400000.00, '2026-07-05', 'Pendiente'),
(1, 19, 2250000.00, '2026-07-12', 'Pagado'),
(1, 20, 720000.00, '2026-07-28', 'Pagado');

-- =====================================================
-- 14. REEMBOLSOS (5 filas)
-- Uno por cada pago Reembolsado (reservas Canceladas).
-- Los de los pagos 8, 10 y 14 son parciales (50 %, política de 3 a 6 días)
-- =====================================================
INSERT INTO reembolso (pago_id, monto, fecha_reembolso) VALUES
(5, 720000.00, '2026-03-16'),
(13, 1120000.00, '2026-05-16'),
(8, 560000.00, '2026-04-08'),
(10, 360000.00, '2026-04-28'),
(14, 1350000.00, '2026-05-28');

-- =====================================================
-- 15. TICKETS (5 filas)
-- =====================================================
INSERT INTO ticket (reserva_id, soporte_id, descripcion, estado, solucion) VALUES
(3, 11, 'El huésped solicita cambio de fecha debido a retraso en vuelo.', 'En proceso', NULL),
(5, 11, 'Solicitud de reembolso por cancelación anticipada.', 'Cerrado', 'Reembolso procesado exitosamente a través de la pasarela de pagos.'),
(9, 11, 'Consulta sobre disponibilidad de estacionamiento nocturno.', 'Abierto', NULL),
(15, 11, 'Problema con la activación de la llave digital de acceso.', 'Cerrado', 'Se reinició el sistema de cerradura inteligente y se entregó acceso.'),
(18, 11, 'Duda sobre factura electrónica para fines corporativos.', 'Abierto', NULL);

-- =====================================================
-- 16. COMISIONES (5 filas)
-- Solo de reservas Finalizadas; 10 % del subtotal; liquidadas desde la fecha de salida
-- =====================================================
INSERT INTO comision (reserva_id, monto, porcentaje, fecha_liquidacion) VALUES
(1, 100000.00, 10.00, '2026-03-05'),
(2, 128000.00, 10.00, '2026-03-06'),
(4, 270000.00, 10.00, '2026-03-18'),
(6, 100000.00, 10.00, '2026-04-05'),
(7, 132000.00, 10.00, '2026-04-10');

-- =====================================================
-- 17. HISTORIAL DE ESTADO (12 filas)
-- Los usuarios 9 (administrador) y 11 (soporte) son quienes hicieron el cambio
-- =====================================================
INSERT INTO historial_estado (usuario_id, reserva_id, pago_id, estado_anterior, estado_nuevo, fecha_hora) VALUES
(9, 1, NULL, 'Pendiente', 'Confirmada', '2026-02-28 10:00:00'),
(9, 5, NULL, 'Confirmada', 'Cancelada', '2026-03-15 14:30:00'),
(11, NULL, 3, 'Pendiente', 'Fallido', '2026-03-06 09:15:00'),
(9, 13, NULL, 'Confirmada', 'Cancelada', '2026-05-15 11:00:00'),
(11, NULL, 5, 'Pagado', 'Reembolsado', '2026-03-16 16:45:00'),
(9, 8, NULL, 'Confirmada', 'Cancelada', '2026-04-07 10:20:00'),
(11, NULL, 8, 'Pagado', 'Reembolsado', '2026-04-08 09:00:00'),
(9, 10, NULL, 'Confirmada', 'Cancelada', '2026-04-27 15:10:00'),
(11, NULL, 10, 'Pagado', 'Reembolsado', '2026-04-28 11:00:00'),
(9, 14, NULL, 'Confirmada', 'Cancelada', '2026-05-27 13:45:00'),
(11, NULL, 14, 'Pagado', 'Reembolsado', '2026-05-28 10:30:00'),
(11, NULL, 13, 'Pagado', 'Reembolsado', '2026-05-16 09:40:00');


-- =====================================================
-- PRUEBAS DE RESTRICCIONES (3 casos obligatorios que deben fallar)
-- Están comentadas a propósito: si se ejecuta el script completo de una vez,
-- el primer error puede revertir todos los datos de arriba.
-- Para probarlas: quita los "--" de UNA prueba, selecciónala y ejecútala sola.
-- =====================================================

-- 1. Viola un CHECK (capacidad <= 0 en habitacion)
-- INSERT INTO habitacion (hotel_id, numero_habitacion, estado, tipo, capacidad, precio_base)
-- VALUES (1, 999, 'Disponible', 'Individual', 0, 150000.00);

-- 2. Viola una llave foránea (anfitrion_id inexistente en hotel)
-- INSERT INTO hotel (anfitrion_id, nombre, descripcion, direccion, ciudad, estado)
-- VALUES (9999, 'Hotel Fantasma', 'Prueba de FK', 'Calle Falsa 123', 'Bogotá', 'Activo');

-- 3. Viola UNIQUE (email duplicado en usuario)
-- INSERT INTO usuario (nombre, email, contrasena, estado)
-- VALUES ('Usuario Duplicado', 'carlos.perez@email.com', 'password123', 'Activo');