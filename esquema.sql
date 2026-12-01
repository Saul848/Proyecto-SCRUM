-- Esquema de ScrumBird (tercera versión), extraído del README original.
-- Sin verificar contra PostgreSQL: ver notas en el README principal.

-- ========================================== -- ELIMINAR Y CREAR ESQUEMA -- ==========================================

DROP SCHEMA IF EXISTS scrumbird CASCADE;

CREATE SCHEMA scrumbird;

SET search_path TO scrumbird, public;

-- ========================================== -- 1. TABLA: usuario -- ==========================================

CREATE TABLE usuario (id SERIAL PRIMARY KEY, nombre VARCHAR(255) NOT NULL, password VARCHAR(255) NOT NULL, correo_electronico VARCHAR(255), nombre_de_usuario VARCHAR(255) NOT NULL );

-- ========================================== -- 2. TABLA: proyecto -- ==========================================

CREATE TABLE proyecto ( id SERIAL PRIMARY KEY, nombre VARCHAR(255) NOT NULL, creador INT, fecha_creacion DATE, duracion VARCHAR(100), FOREIGN KEY (creador) REFERENCES usuario(id) );

-- ========================================== -- 3. TABLA: trabajando_en_proyecto -- Llave primaria compuesta: NO modificar -- ==========================================

CREATE TABLE trabajando_en_proyecto (id_usuario INT, id_proyecto INT, rol VARCHAR(100), PRIMARY KEY (id_usuario, id_proyecto), FOREIGN KEY (id_usuario) REFERENCES usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE );

-- ========================================== -- 4. TABLA: mensaje -- ==========================================

CREATE TABLE mensaje (id SERIAL PRIMARY KEY, id_autor INT, id_usuario_destino INT, fecha TIMESTAMP NOT NULL, mensaje VARCHAR(255) NOT NULL, FOREIGN KEY (id_autor) REFERENCES usuario(id), FOREIGN KEY (id_usuario_destino) REFERENCES usuario(id);

-- ========================================== -- 5. TABLA: grupo -- ==========================================

CREATE TABLE grupo ( id SERIAL PRIMARY KEY, nombre VARCHAR(255) NOT NULL, descripcion VARCHAR(255), id_proyecto INT, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE);

-- ========================================== -- 6. TABLA: esta_en_grupo -- Llave primaria compuesta: NO modificar -- ==========================================

CREATE TABLE esta_en_grupo ( id_usuario INT, id_grupo INT, administrador BOOLEAN DEFAULT FALSE NOT NULL, PRIMARY KEY (id_usuario, id_grupo), FOREIGN KEY (id_usuario) REFERENCES usuario(id), FOREIGN KEY (id_grupo) REFERENCES grupo(id));

-- ========================================== -- 7. TABLA: mensaje_grupo -- ==========================================

CREATE TABLE mensaje_grupo ( id SERIAL PRIMARY KEY, id_autor INT, id_grupo_destino INT, fecha TIMESTAMP NOT NULL, mensaje VARCHAR(255) NOT NULL, FOREIGN KEY (id_autor) REFERENCES usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_grupo_destino) REFERENCES grupo(id) ON DELETE CASCADE );

-- ========================================== -- 8. TABLA: sprint -- ==========================================

CREATE TABLE sprint (id SERIAL PRIMARY KEY, no_iteracion INT NOT NULL, objetivo VARCHAR(255), fecha_inicio DATE, fecha_fin DATE, id_proyecto INT NOT NULL, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE);

-- ========================================== -- 9. TABLA: historia_de_usuario -- ==========================================

CREATE TABLE historia_de_usuario (id SERIAL PRIMARY KEY, numero_de_historia INT NOT NULL, nombre VARCHAR(255) NOT NULL, descripcion VARCHAR(255) NOT NULL, valor INT NOT NULL, prioridad BOOLEAN NOT NULL DEFAULT FALSE, horas_estimadas INT NOT NULL DEFAULT 0, factor_de_complejidad DOUBLE PRECISION NOT NULL DEFAULT 1.0, horas_calculadas DOUBLE PRECISION GENERATED ALWAYS AS (horas_estimadas * factor_de_complejidad) STORED, id_proyecto INT, asignado_al_sprint INT, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE, FOREIGN KEY (asignado_al_sprint) REFERENCES sprint(id) ON DELETE SET NULL);

-- Función que calcula el siguiente número de historia por proyecto en la tabla historia_de_usuario 
CREATE OR REPLACE FUNCTION scrumbird.fn_siguiente_numero_historia() RETURNS TRIGGER AS $$ BEGIN 

-- Busca el número de historia más alto actual para este proyecto específico y le suma 1, si no hay empieza en 1 
SELECT COALESCE(MAX(numero_de_historia), 0) + 1 INTO NEW.numero_de_historia FROM scrumbird.historia_de_usuario WHERE id_proyecto = NEW.id_proyecto; RETURN NEW; END; $$ LANGUAGE plpgsql;

-- Crear el trigger que se ejecuta automáticamente antes de cada inserción en la tabla de historia_de_usuario 
CREATE TRIGGER trg_autoincrement_numero_historia BEFORE INSERT ON scrumbird.historia_de_usuario FOR EACH ROW EXECUTE FUNCTION scrumbird.fn_siguiente_numero_historia();

-- ========================================== -- 10. TABLA: criterios_de_aceptacion -- ==========================================

CREATE TABLE criterios_de_aceptacion (id SERIAL PRIMARY KEY, numero_de_criterio INT NOT NULL, criterios_de_aceptacion VARCHAR(255) NOT NULL, id_historia INT NOT NULL, id_proyecto INT NOT NULL, FOREIGN KEY (id_historia) REFERENCES historia_de_usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE);

INSERT INTO criterios_de_aceptacion (numero_de_criterio, criterios_de_aceptacion, id_historia, id_proyecto) VALUES
-- Historia 1: Autenticación
(1, 'Dado que el usuario introduce credenciales válidas, cuando presione Iniciar Sesión, el sistema deberá redirigirlo al dashboard principal.', 1, 1),
(2, 'Dado que el usuario introduce una contraseña incorrecta, cuando presione Iniciar Sesión, el sistema mostrará un mensaje de alerta de credenciales inválidas.', 1, 1),
(3, 'Dado que el campo de correo está vacío, cuando el usuario intente enviar el formulario, el sistema resaltará el campo requerido.', 1, 1),

-- Historia 7: Registro de Usuarios
(1, 'Dado que un nuevo usuario llena todos los campos obligatorios del registro, cuando presione Registrarse, se creará la cuenta en el sistema.', 7, 1),
(2, 'Dado que el correo ingresado ya existe en la base de datos, cuando se valide el formulario, el sistema notificará que el correo no está disponible.', 7, 1),
(3, 'Dado que la contraseña no cumple con la complejidad requerida, cuando el usuario intente enviar el registro, se mostrarán las reglas faltantes.', 7, 1),

-- Historia 8: Gestión de Roles
(1, 'Dado que el administrador selecciona un usuario, cuando le asigne un nuevo rol, los permisos correspondientes se actualizarán de inmediato.', 8, 1),
(2, 'Dado que se crea un rol personalizado, cuando se guarden los permisos seleccionados, el rol estará disponible para asignación.', 8, 1),
(3, 'Dado que un usuario sin rol administrativo intente acceder al panel de gestión de roles, el sistema denegará el acceso con un error 403.', 8, 1),

-- Historia 9: Recuperación de Contraseña
(1, 'Dado que el usuario solicita restablecer su contraseña, cuando ingrese su correo registrado, el sistema enviará un enlace con un token de verificación.', 9, 1),
(2, 'Dado que el token de recuperación haya expirado (más de 24 horas), cuando el usuario abra el enlace, se le indicará que solicite uno nuevo.', 9, 1),
(3, 'Dado que el usuario ingrese la nueva contraseña y confirme, cuando guarde los cambios, la contraseña antigua quedará invalidada.', 9, 1),

-- Historia 10: Creación de Proyectos
(1, 'Dado que el gestor del proyecto completa el nombre y descripción del proyecto, cuando confirme la creación, el proyecto aparecerá en la lista activa.', 10, 1),
(2, 'Dado que el nombre del proyecto está en blanco, cuando el usuario intente guardarlo, el sistema mostrará una validación de campo obligatorio.', 10, 1),
(3, 'Dado que se crea un proyecto exitosamente, el sistema asignará automáticamente al usuario creador el rol de Propietario del Proyecto.', 10, 1),

-- Historia 11: Gestión de Sprints
(1, 'Dado que se define una fecha de inicio y fin para un nuevo sprint, cuando el usuario guarde la configuración, el sprint cambiará a estado Planificado.', 11, 1),
(2, 'Dado que exista un sprint actualmente en curso, cuando el usuario inicie un nuevo sprint, el sistema le solicitará cerrar o completar el sprint activo.', 11, 1),
(3, 'Dado que el usuario decida cerrar un sprint, cuando confirme la acción, todas las historias no finalizadas pasarán automáticamente al backlog.', 11, 1),

-- Historia 12: Creación de Historias
(1, 'Dado que el usuario ingresa el nombre, descripción y puntos de historia, cuando presione Guardar, la historia se registrará en el backlog del proyecto.', 12, 1),
(2, 'Dado que se cree una historia de usuario, el sistema asignará por defecto el estado de prioridad en true/habilitado.', 12, 1),
(3, 'Dado que se ingrese una estimación en puntos de historia menor o igual a cero, el sistema rechazará la entrada exigiendo un valor entero positivo.', 12, 1),

-- Historia 13: Criterios de Aceptación
(1, 'Dado que el usuario selecciona una historia de usuario, cuando añada una nueva línea de criterio de aceptación, este se asociará correctamente a la historia.', 13, 1),
(2, 'Dado que se agreguen múltiples criterios a una historia, cuando se guarden, el sistema listará secuencialmente cada numero_de_criterio.', 13, 1),
(3, 'Dado que el usuario elimine un criterio de aceptación existente, cuando confirme la eliminación, se actualizará el listado sin afectar la historia.', 13, 1),

-- Historia 14: Asignación de Tareas
(1, 'Dado que el líder de equipo selecciona una tarea dentro de la historia, cuando elija a un desarrollador de la lista, la tarea quedará vinculada al usuario.', 14, 1),
(2, 'Dado que a un desarrollador se le asigna una tarea, cuando ocurra el cambio, se le notificará vía interfaz o correo sobre la nueva asignación.', 14, 1),
(3, 'Dado que se reasigne una tarea a otro integrante, el historial de la tarea deberá registrar el cambio de responsable previo.', 14, 1),

-- Historia 15: Generación de Reportes
(1, 'Dado que el gestor solicita un reporte de avance de sprint, cuando presione Exportar, el sistema procesará las métricas y enviará los datos requeridos.', 15, 1),
(2, 'Dado que el rango de fechas seleccionado para el reporte no contenga datos, el sistema informará que no hay información disponible para generar gráficos.', 15, 1),
(3, 'Dado que el reporte de métricas contenga más de 100 registros, el sistema optimizará la exportación generando el documento en segundo plano.', 15, 1),

-- Historia 16: Módulo de Comentarios
(1, 'Dado que un usuario escribe un comentario en el detalle de una historia, cuando presione Enviar, el comentario se publicará indicando autor, fecha y hora.', 16, 1),
(2, 'Dado que un autor desea modificar su comentario previo, cuando guarde la edición, el sistema etiquetará el mensaje con la marca de Editado.', 16, 1),
(3, 'Dado que el comentario enviado no contenga texto ni adjuntos, cuando el usuario intente publicar, la plataforma impedirá el envío de entradas vacías.', 16, 1);
-- ========================================== -- 11. TABLA: comentario -- ==========================================

CREATE TABLE comentario (id SERIAL PRIMARY KEY, emisor INT NOT NULL, id_historia INT NOT NULL, fecha_ultima_modificacion DATE NOT NULL, contenido VARCHAR(255) NOT NULL, id_proyecto INT NOT NULL, FOREIGN KEY (emisor) REFERENCES usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_historia) REFERENCES historia_de_usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE);

-- ========================================== -- 12. TABLA: trabajando_en_historia -- ==========================================

CREATE TABLE trabajando_en_historia (id SERIAL PRIMARY KEY, responsable INT NOT NULL, historia_asignada INT NOT NULL, estado VARCHAR(100) NOT NULL DEFAULT 'por-empezar' CHECK (estado IN ('por-empezar', 'en-progreso', 'en-revision', 'terminado')), evidencias_desarrollo VARCHAR(255), id_proyecto INT NOT NULL, FOREIGN KEY (responsable) REFERENCES usuario(id) ON DELETE CASCADE, FOREIGN KEY (historia_asignada) REFERENCES historia_de_usuario(id) ON DELETE CASCADE, FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE);

-- ========================================== -- 13. TABLA: tipo_reunion -- ========================================== -- 

CREATE TABLE tipo_reunion ( id SERIAL PRIMARY KEY, nombre VARCHAR(255) NOT NULL, duracion_estimada VARCHAR(100), participantes_requeridos VARCHAR(255));

-- ========================================== -- 14. TABLA: reunion -- ========================================== -- 

CREATE TABLE reunion (id SERIAL PRIMARY KEY, id_proyecto INT NOT NULL, id_sprint INT NOT NULL, id_tipo_reunion INT NOT NULL, nombre VARCHAR(255) NOT NULL, fecha_inicio DATE, fecha_fin DATE, estado VARCHAR(100), FOREIGN KEY (id_proyecto) REFERENCES proyecto(id) ON DELETE CASCADE, FOREIGN KEY (id_sprint) REFERENCES sprint(id) ON DELETE SET NULL, FOREIGN KEY (id_tipo_reunion) REFERENCES tipo_reunion(id) ON DELETE CASCADE);

-- ========================================== -- 15. TABLA: reunion_participante (Llave primaria compuesta) -- ========================================== -- 

DROP TABLE reunion_participante; CREATE TABLE reunion_participante ( id_reunion INT, id_usuario INT, anotaciones VARCHAR(255), PRIMARY KEY (id_reunion, id_usuario), FOREIGN KEY (id_reunion) REFERENCES reunion(id) ON DELETE CASCADE, FOREIGN KEY (id_usuario) REFERENCES usuario(id) ON DELETE CASCADE );

-- ========================================== -- 16. TABLA: resumen_reunion -- ========================================== -- 

DROP TABLE resumen_reunion; CREATE TABLE resumen_reunion ( id_reunion INT PRIMARY KEY, requisitos_seleccionados TEXT, dudas_comentadas TEXT, FOREIGN KEY (id_reunion) REFERENCES reunion(id) ON DELETE CASCADE );

-- ========================================== -- 17. TABLA: resumen_reunion -- ========================================== -- 

CREATE TABLE scrumbird.registro_tiempos (id_registro SERIAL PRIMARY KEY, hora_inicio TIMESTAMP NOT NULL, hora_final TIMESTAMP, tiempo_total INTERVAL, actividad TEXT, hecho TEXT, pendiente TEXT, id_usuario INTEGER NOT NULL REFERENCES scrumbird.usuario(id));

-- ========================================== -- 18. TABLA: modulos -- ==========================================
CREATE TABLE scrumbird.modulos ( id SERIAL PRIMARY KEY, nombre VARCHAR(100) NOT NULL, numero_modulo INTEGER NOT NULL, numero_secciones INTEGER DEFAULT 0, objetivo TEXT);

-- ========================================== -- 19. TABLA: secciones -- ==========================================
CREATE TABLE scrumbird.secciones ( id SERIAL PRIMARY KEY, nombre VARCHAR(100) NOT NULL, numero_seccion INTEGER NOT NULL, numero_paginas INTEGER NOT NULL, id_modulo INTEGER NOT NULL REFERENCES scrumbird.modulos(id) );

-- ========================================== -- 20. TABLA: progreso_capacitacion -- ==========================================
CREATE TABLE scrumbird.progreso_capacitacion ( id_usuario INTEGER PRIMARY KEY REFERENCES scrumbird.usuario(id), modulo_actual INTEGER NOT NULL REFERENCES scrumbird.modulos(id), seccion_actual INTEGER NOT NULL REFERENCES scrumbird.secciones(id), guia_terminada BOOLEAN NOT NULL DEFAULT FALSE );

-- ==========================================
-- INSERTAR DATOS DE PRUEBA Los ID SERIAL se generan automáticamente
-- ==========================================

-- 1. TABLA: usuario
INSERT INTO usuario (nombre, password, correo_electronico, nombre_de_usuario) VALUES 
('Ana Pérez', 'pass123', 'ana@example.com', 'ana_p'), 
('Carlos Gómez', 'pass456', 'carlos@example.com', 'carlos_g'), 
('Sofía Ruiz', 'pass789', 'sofia@example.com', 'sofia_r');

-- 2. TABLA: grupo
INSERT INTO grupo (nombre, descripcion, id_proyecto) VALUES 
('Equipo Frontend', 'Desarrolladores de la interfaz de usuario', 1), 
('Equipo Backend', 'Desarrolladores de servicios y base de datos', 2), 
('Equipo QA', 'Control de calidad y pruebas de software', 3);

-- 3. TABLA: proyecto
INSERT INTO proyecto (nombre, creador, fecha_creacion, duracion) VALUES 
('ScrumBird Web', 1, '2026-01-10', '3 meses'), 
('App Móvil ScrumBird', 2, '2026-02-15', '4 meses'), 
('Portal de Reportes', 3, '2026-03-01', '2 meses');

-- 4. TABLA: trabajando_en_proyecto
INSERT INTO trabajando_en_proyecto (id_usuario, id_proyecto, rol) VALUES 
(1, 1, 'Product Owner'), 
(2, 2, 'Scrum Master'), 
(3, 3, 'Developer');

-- 5. TABLA: mensaje
INSERT INTO mensaje (id_autor, id_usuario_destino, fecha, mensaje) VALUES 
(1, 2, '2026-10-18 09:00:00', 'Hola Carlos, ¿cómo va el avance del sprint?'), 
(2, 1, '2026-10-18 09:05:00', 'Hola Ana, todo en orden por aquí.'), 
(3, 1, '2026-10-18 10:30:00', 'Ana, ¿puedes revisar los pendientes?');

-- 6. TABLA: esta_en_grupo
INSERT INTO esta_en_grupo (id_usuario, id_grupo, administrador) VALUES 
(1, 1, TRUE), 
(2, 2, FALSE), 
(3, 3, FALSE);

-- 7. TABLA: mensaje_grupo
INSERT INTO mensaje_grupo (id_autor, id_grupo_destino, fecha, mensaje) VALUES 
(1, 1, '2026-10-18 11:00:00', 'Bienvenidos a la reunión del equipo frontend'), 
(2, 2, '2026-10-18 11:15:00', 'Actualización de la base de datos completada'), 
(3, 3, '2026-10-18 11:30:00', 'Casos de prueba subidos al repositorio');

-- 8. TABLA: sprint
INSERT INTO sprint (no_iteracion, objetivo, fecha_inicio, fecha_fin, id_proyecto) VALUES 
(1, 'Configuración inicial y login', '2026-01-10', '2026-01-24', 1), 
(1, 'Estructura base de la app móvil', '2026-02-15', '2026-03-01', 2), 
(1, 'Diseño de base de datos de reportes', '2026-03-01', '2026-03-15', 3);

INSERT INTO sprint (no_iteracion, objetivo, fecha_inicio, fecha_fin, id_proyecto) VALUES 
(2, NULL, NULL, NULL, 1),
(3, NULL, NULL, NULL, 2),
(4, NULL, NULL, NULL, 3);

-- 9. TABLA: historia_de_usuario (Adaptado a columnas: valor y horas_estimadas)
INSERT INTO historia_de_usuario (nombre, descripcion, valor, horas_estimadas, factor_de_complejidad, id_proyecto, asignado_al_sprint, prioridad) VALUES 
('Autenticación', 'Permitir iniciar sesión', 10, 5, 1.5, 1, 1, TRUE), 
('Splash Screen', 'Mostrar pantalla de carga', 5, 3, 1.0, 2, 2, TRUE), 
('Exportar PDF', 'Exportar datos a formato PDF', 8, 8, 2.0, 3, 3, TRUE);

-- 10. TABLA: criterios_de_aceptacion (Todos tus criterios originales conservados)
INSERT INTO criterios_de_aceptacion (numero_de_criterio, criterios_de_aceptacion, id_historia, id_proyecto) VALUES
-- Historia 1: Autenticación
(1, 'Dado que el usuario introduce credenciales válidas, cuando presione Iniciar Sesión, el sistema deberá redirigirlo al dashboard principal.', 1, 1),
(2, 'Dado que el usuario introduce una contraseña incorrecta, cuando presione Iniciar Sesión, el sistema mostrará un mensaje de alerta de credenciales inválidas.', 1, 1),
(3, 'Dado que el campo de correo está vacío, cuando el usuario intente enviar el formulario, el sistema resaltará el campo requerido.', 1, 1),

-- Historia 7: Registro de Usuarios (Ajustado a IDs existentes de prueba)
(1, 'Dado que un nuevo usuario llena todos los campos obligatorios del registro, cuando presione Registrarse, se creará la cuenta en el sistema.', 1, 1),
(2, 'Dado que el correo ingresado ya existe en la base de datos, cuando se valide el formulario, el sistema notificará que el correo no está disponible.', 1, 1),
(3, 'Dado que la contraseña no cumple con la complejidad requerida, cuando el usuario intente enviar el registro, se mostrarán las reglas faltantes.', 1, 1),

-- Historia 8: Gestión de Roles
(1, 'Dado que el administrador selecciona un usuario, cuando le asigne un nuevo rol, los permisos correspondientes se actualizarán de inmediato.', 1, 1),
(2, 'Dado que se crea un rol personalizado, cuando se guarden los permisos seleccionados, el rol estará disponible para asignación.', 1, 1),
(3, 'Dado que un usuario sin rol administrativo intente acceder al panel de gestión de roles, el sistema denegará el acceso con un error 403.', 1, 1),

-- Historia 9: Recuperación de Contraseña
(1, 'Dado que el usuario solicita restablecer su contraseña, cuando ingrese su correo registrado, el sistema enviará un enlace con un token de verificación.', 2, 2),
(2, 'Dado que el token de recuperación haya expirado (más de 24 horas), cuando el usuario abra el enlace, se le indicará que solicite uno nuevo.', 2, 2),
(3, 'Dado que el usuario ingrese la nueva contraseña y confirme, cuando guarde los cambios, la contraseña antigua quedará invalidada.', 2, 2),

-- Historia 10: Creación de Proyectos
(1, 'Dado que el gestor del proyecto completa el nombre y descripción del proyecto, cuando confirme la creación, el proyecto aparecerá en la lista activa.', 2, 2),
(2, 'Dado que el nombre del proyecto está en blanco, cuando el usuario intente guardarlo, el sistema mostrará una validación de campo obligatorio.', 2, 2),
(3, 'Dado que se crea un proyecto exitosamente, el sistema asignará automáticamente al usuario creador el rol de Propietario del Proyecto.', 2, 2),

-- Historia 11: Gestión de Sprints
(1, 'Dado que se define una fecha de inicio y fin para un nuevo sprint, cuando el usuario guarde la configuración, el sprint cambiará a estado Planificado.', 2, 2),
(2, 'Dado que exista un sprint actualmente en curso, cuando el usuario inicie un nuevo sprint, el sistema le solicitará cerrar o completar el sprint activo.', 2, 2),
(3, 'Dado que el usuario decida cerrar un sprint, cuando confirme la acción, todas las historias no finalizadas pasarán automáticamente al backlog.', 2, 2),

-- Historia 12: Creación de Historias
(1, 'Dado que el usuario ingresa el nombre, descripción y puntos de historia, cuando presione Guardar, la historia se registrará en el backlog del proyecto.', 3, 3),
(2, 'Dado que se cree una historia de usuario, el sistema asignará por defecto el estado de prioridad en true/habilitado.', 3, 3),
(3, 'Dado que se ingrese una estimación en puntos de historia menor o igual a cero, el sistema rechazará la entrada exigiendo un valor entero positivo.', 3, 3),

-- Historia 13: Criterios de Aceptación
(1, 'Dado que el usuario selecciona una historia de usuario, cuando añada una nueva línea de criterio de aceptación, este se asociará correctamente a la historia.', 3, 3),
(2, 'Dado que se agreguen múltiples criterios a una historia, cuando se guarden, el sistema listará secuencialmente cada numero_de_criterio.', 3, 3),
(3, 'Dado que el usuario elimine un criterio de aceptación existente, cuando confirme la eliminación, se actualizará el listado sin afectar la historia.', 3, 3);

-- 11. TABLA: comentario
INSERT INTO comentario (emisor, id_historia, fecha_ultima_modificacion, contenido, id_proyecto) VALUES 
(1, 1, '2026-10-18', 'Excelente avance en el login', 1), 
(2, 2, '2026-10-18', 'Falta afinar la resolución de la imagen', 2), 
(3, 3, '2026-10-18', 'Revisar la paginación del reporte', 3);

-- 12. TABLA: trabajando_en_historia
INSERT INTO trabajando_en_historia (responsable, historia_asignada, estado, evidencias_desarrollo, id_proyecto) VALUES 
(1, 1, 'en-progreso', 'commit_hash_123', 1), 
(2, 2, 'terminado', 'commit_hash_456', 2), 
(3, 3, 'por-empezar', 'sin evidencias', 3);

SELECT * FROM scrumbird.usuario; SELECT * FROM scrumbird.grupo; SELECT * FROM scrumbird.proyecto; SELECT * FROM scrumbird.trabajando_en_proyecto; SELECT * FROM scrumbird.mensaje; SELECT * FROM scrumbird.esta_en_grupo; SELECT * FROM scrumbird.mensaje_grupo; SELECT * FROM scrumbird.sprint; SELECT * FROM scrumbird.historia_de_usuario; SELECT * FROM scrumbird.criterios_de_aceptacion; SELECT * FROM scrumbird.comentario; SELECT * FROM scrumbird.trabajando_en_historia;

-- ========================================== -- PROCEDIMIENTOS ALMACENADOS -- ===============================

-- Obtiene el detalle completo de todas las historias de usuario asociadas 
-- a un proyecto y sprint específicos, incluyendo sus criterios de aceptación.
CREATE OR REPLACE FUNCTION scrumbird.sp_obtener_todas_historias_detalle(
    p_id_proyecto INT,
    p_id_sprint INT
)
RETURNS TABLE (
    historia_id INT,
    titulo VARCHAR(255),
    estado_actual VARCHAR(100),
    no_historia INT,
    no_sprint INT,
    horas_estimadas INT,
    nombre_responsable VARCHAR(255),
    descripcion VARCHAR(255),
    criterios_aceptacion TEXT,
    evidencias_servidor VARCHAR(255),
    comentarios TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        h.id AS historia_id,
        h.nombre AS titulo,
        COALESCE(t.estado, 'Sin asignar') AS estado_actual,
        h.id AS no_historia,
        COALESCE(s.no_iteracion, 0) AS no_sprint,
        h.horas_estimadas,
        COALESCE(u.nombre, 'Sin asignar') AS nombre_responsable,
        h.descripcion,
        COALESCE(
            (SELECT STRING_AGG('Criterio ' || ca.numero_de_criterio || ': ' || ca.criterios_de_aceptacion, ' | ' ORDER BY ca.numero_de_criterio)
             FROM scrumbird.criterios_de_aceptacion ca
             WHERE ca.id_historia = h.id), 
            'Sin criterios de aceptación'
        ) AS criterios_aceptacion,
        COALESCE(t.evidencias_desarrollo, 'Sin evidencias') AS evidencias_servidor,
        COALESCE(
            (SELECT STRING_AGG(c.contenido || ' (Por: ' || us_com.nombre || ' el ' || c.fecha_ultima_modificacion, ' | ')
             FROM scrumbird.comentario c
             JOIN scrumbird.usuario us_com ON c.emisor = us_com.id
             WHERE c.id_historia = h.id), 
            'Sin comentarios'
        ) AS comentarios
    FROM scrumbird.historia_de_usuario h
    LEFT JOIN scrumbird.sprint s ON h.asignado_al_sprint = s.id
    LEFT JOIN scrumbird.trabajando_en_historia t ON h.id = t.historia_asignada
    LEFT JOIN scrumbird.usuario u ON t.responsable = u.id
    WHERE h.id_proyecto = p_id_proyecto 
      AND (h.asignado_al_sprint = p_id_sprint OR p_id_sprint IS NULL);
END;
$$ LANGUAGE plpgsql;

-- Obtiene el detalle completo únicamente de las historias de usuario 
-- asignadas a un desarrollador en específico, incluyendo sus criterios de aceptación.
CREATE OR REPLACE FUNCTION scrumbird.sp_obtener_historias_por_desarrollador(
    p_id_proyecto INT,
    p_id_sprint INT,
    p_id_desarrollador INT
)
RETURNS TABLE (
    historia_id INT,
    titulo VARCHAR(255),
    estado_actual VARCHAR(100),
    no_historia INT,
    no_sprint INT,
    horas_estimadas INT,
    nombre_responsable VARCHAR(255),
    descripcion VARCHAR(255),
    criterios_aceptacion TEXT,
    evidencias_servidor VARCHAR(255),
    comentarios TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        h.id AS historia_id,
        h.nombre AS titulo,
        COALESCE(t.estado, 'Sin asignar') AS estado_actual,
        h.id AS no_historia,
        COALESCE(s.no_iteracion, 0) AS no_sprint,
        h.horas_estimadas,
        COALESCE(u.nombre, 'Sin asignar') AS nombre_responsable,
        h.descripcion,
        COALESCE(
            (SELECT STRING_AGG('Criterio ' || ca.numero_de_criterio || ': ' || ca.criterios_de_aceptacion, ' | ' ORDER BY ca.numero_de_criterio)
             FROM scrumbird.criterios_de_aceptacion ca
             WHERE ca.id_historia = h.id), 
            'Sin criterios de aceptación'
        ) AS criterios_aceptacion,
        COALESCE(t.evidencias_desarrollo, 'Sin evidencias') AS evidencias_servidor,
        COALESCE(
            (SELECT STRING_AGG(c.contenido || ' (Por: ' || us_com.nombre || ' el ' || c.fecha_ultima_modificacion, ' | ')
             FROM scrumbird.comentario c
             JOIN scrumbird.usuario us_com ON c.emisor = us_com.id
             WHERE c.id_historia = h.id), 
            'Sin comentarios'
        ) AS comentarios
    FROM scrumbird.historia_de_usuario h
    LEFT JOIN scrumbird.sprint s ON h.asignado_al_sprint = s.id
    JOIN scrumbird.trabajando_en_historia t ON h.id = t.historia_asignada
    JOIN scrumbird.usuario u ON t.responsable = u.id
    WHERE h.id_proyecto = p_id_proyecto 
      AND t.responsable = p_id_desarrollador
      AND (h.asignado_al_sprint = p_id_sprint OR p_id_sprint IS NULL);
END;
$$ LANGUAGE plpgsql;

-- Actualiza el estado de la historia en la tabla trabajando_en_historia 
CREATE OR REPLACE PROCEDURE scrumbird.sp_actualizar_estado_historia( p_id_historia INT, p_id_proyecto INT, p_nuevo_estado VARCHAR(100) ) LANGUAGE plpgsql AS $$ BEGIN

-- filtrando por la historia y el proyecto correspondientes
UPDATE scrumbird.trabajando_en_historia
SET estado = p_nuevo_estado
WHERE historia_asignada = p_id_historia 
  AND id_proyecto = p_id_proyecto;

-- Opcional: Validar si se afectó algún registro
IF NOT FOUND THEN
    RAISE EXCEPTION 'No se encontró un registro activo para la historia con ID % en el proyecto %', p_id_historia, p_id_proyecto;
END IF;
END; $$;

========================================= Triggers ================================================
--Triger para actualizar el numero de secciones ------------------
CREATE OR REPLACE FUNCTION scrumbird.actualizar_numero_secciones()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE scrumbird.modulos
        SET numero_secciones = (SELECT COUNT(*) FROM scrumbird.secciones WHERE id_modulo = NEW.id_modulo)
        WHERE id = NEW.id_modulo;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE scrumbird.modulos
        SET numero_secciones = (SELECT COUNT(*) FROM scrumbird.secciones WHERE id_modulo = OLD.id_modulo)
        WHERE id = OLD.id_modulo;
        RETURN OLD;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_actualizar_numero_secciones
AFTER INSERT OR DELETE ON scrumbird.secciones
FOR EACH ROW EXECUTE FUNCTION scrumbird.actualizar_numero_secciones();



--Trigger para crear una tabla de progreso de capacitación al crear un usuario ---------------
CREATE OR REPLACE FUNCTION scrumbird.crear_progreso_inicial()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO scrumbird.progreso_capacitacion (id_usuario, modulo_actual, seccion_actual)
    VALUES (
        NEW.id,
        (SELECT id FROM scrumbird.modulos WHERE numero_modulo = 1),
        (SELECT id FROM scrumbird.secciones WHERE numero_seccion = 1 AND id_modulo = (SELECT id FROM scrumbird.modulos WHERE numero_modulo = 1))
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_crear_progreso_inicial
AFTER INSERT ON scrumbird.usuario
FOR EACH ROW EXECUTE FUNCTION scrumbird.crear_progreso_inicial();
