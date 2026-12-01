# ScrumBird – Proyecto SCRUM

Aplicación web para gestionar proyectos con metodología Scrum, desarrollada para la materia **Gestión de Procesos de Desarrollo de Software (GPDS)**.

Permite crear proyectos e invitar colaboradores por correo, y trabajar con tres paneles según el rol: **Facilitador**, **Desarrollador** y **Cliente**.

## Funcionalidades

- Registro e inicio de sesión de usuarios (contraseñas con `bcryptjs`)
- Proyectos, invitaciones por correo (aceptar / rechazar mediante enlace)
- Product Backlog, épicas e historias de usuario con criterios de aceptación
- Sprints, Sprint Planning y Sprint Backlog (tablero Kanban)
- Planning Poker en tiempo real y asignación de tareas (Socket.IO)
- Reuniones, impedimentos y registro de tiempos
- Mensajería directa y por grupos
- Gráficas de burndown (producto y sprint)
- Evidencias por historia y material general del proyecto (subida de archivos)
- Módulo de capacitación (guía por módulos y secciones)

## Tecnologías

| Capa | Tecnología |
|---|---|
| Backend | Node.js, Express 5 |
| Tiempo real | Socket.IO 4 |
| Base de datos | PostgreSQL (driver `pg`), esquema `scrumbird` |
| Archivos | Multer |
| Correo | Nodemailer (SMTP de Gmail) |
| Frontend | HTML, CSS y JavaScript estático servido desde `public/` |
| Documentación | JSDoc |

## Requisitos previos

- **Node.js** 18 o superior (probado con Node 22) y **npm**
- **PostgreSQL** accesible (local o en la nube)
- Una cuenta de Gmail con *contraseña de aplicación*, solo si quieres enviar invitaciones por correo

## Instalación

```bash
git clone https://github.com/Saul848/Proyecto-SCRUM.git
cd Proyecto-SCRUM
npm install
```

Si descargaste el ZIP, descomprímelo, entra a la carpeta y ejecuta `npm install`.

## Configuración

### 1. Variables de entorno

Crea un archivo `.env` en la raíz del proyecto (ya está en `.gitignore`):

```env
# Base de datos PostgreSQL
PGHOST=localhost
PGPORT=5432
PGDATABASE=scrum
PGUSER=postgres
PGPASSWORD=tu_contraseña

# Correo para enviar invitaciones (opcional)
EMAIL_USER=tu_correo@gmail.com
EMAIL_PASS=tu_contraseña_de_aplicacion
```

| Variable | Uso | Obligatoria |
|---|---|---|
| `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER`, `PGPASSWORD` | Conexión a PostgreSQL | Sí (ver advertencia) |
| `EMAIL_USER`, `EMAIL_PASS` | Cuenta SMTP para las invitaciones a proyectos | Solo para invitaciones |

> ⚠️ **Importante:** en `poolDb.js` hay valores por defecto (host, usuario y contraseña de una base de datos en Aiven) que se usan si no defines las variables `PG*`. Eso significa que, sin `.env`, la aplicación se conecta a esa base remota compartida. Recomendación: define siempre tu propio `.env`, elimina esos valores del código y **cambia la contraseña de esa base de datos**, ya que está en el repositorio.

### 2. Base de datos

La aplicación usa el esquema `scrumbird` en PostgreSQL.

1. Crea la base de datos:
   ```bash
   createdb -U postgres scrum
   ```
2. Crea las tablas, funciones y procedimientos con el script SQL incluido en `database/schema_tercera_version.sql` (es el SQL que estaba en el README anterior).
   ```bash
   psql -U postgres -d scrum -f database/schema_tercera_version.sql
   ```
3. Aplica las migraciones de `database/migrations/` (una sola vez por base de datos):
   ```bash
   psql -U postgres -d scrum -f database/migrations/20261122_agregar_horas_reales.sql
   ```

**Pendiente de revisar por el equipo:**

- El código consulta las tablas `canal`, `epicas`, `impedimento`, `burndown_cierre` y `burndown_diario`, pero **no tienen `CREATE TABLE` en el script SQL del repositorio**. Si tu base es nueva, deberás crearlas (la migración incluida solo agrega columnas a `burndown_cierre` y `burndown_diario`, por lo que esas tablas deben existir antes).
- El script contiene líneas `DROP TABLE reunion_participante;` y `DROP TABLE resumen_reunion;` que fallan en una base vacía porque esas tablas aún no existen. Elimina esos `DROP` o ejecuta el script sin `ON_ERROR_STOP`.
- Los usuarios de prueba del script tienen contraseñas en texto plano, pero el login compara contra un hash `bcrypt`, por lo que **no podrás iniciar sesión con ellos**. Crea tu usuario desde la pantalla de registro.
- Este script no se ejecutó contra una base PostgreSQL al preparar este README, así que conviene probarlo antes de darlo por bueno.

### 3. Certificados HTTPS

El servidor solo funciona por HTTPS y lee `certs/key.pem` y `certs/cert.pem` (ya incluidos, autofirmados). Si faltan o quieres regenerarlos:

```bash
openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -keyout certs/key.pem -out certs/cert.pem -subj "/CN=localhost"
```

## Ejecución

Si se conserva la conexion a la base de datos en aiven, mientras se este conectado en RIUV
se recomienda usar vpn o conectarse a otra red que permita el trafico a la base de datos

```bash
npm start
```

Verás `HTTPS en https://localhost:8443`. Abre en el navegador:

**https://localhost:8443/html/login.html**

| Puerto | Función |
|---|---|
| `8443` | Aplicación (HTTPS + Socket.IO) |
| `8082` | Redirige cualquier petición HTTP a `https://<host>:8443` |

Como el certificado es autofirmado, el navegador mostrará una advertencia de seguridad; acepta continuar (solo para desarrollo).

> La ruta `/` sirve `public/index.html`, que es una página de prueba. El punto de entrada real es `/html/login.html`.

### Flujo básico de uso

1. Regístrate o inicia sesión en `login.html`.
2. Crea un proyecto e invita colaboradores indicando su correo y rol (Facilitador, Desarrollador o Cliente).
3. Cada invitado recibe un correo con enlaces para aceptar o rechazar.
4. Al entrar al proyecto, cada usuario es llevado al panel de su rol.

## Solución de problemas

**`Error: Cannot find module './routes/sprintsRoutes'` (Linux / macOS)**
`app.js` importa `./routes/sprintsRoutes`, pero el archivo se llama `routes/SprintsRoutes.js`. En Windows funciona porque no distingue mayúsculas, pero en Linux y macOS sí. Solución:

```bash
git mv routes/SprintsRoutes.js routes/sprintsRoutes.js
```

(o cambia el `require` en `app.js` a `./routes/SprintsRoutes`). Con ese ajuste, el servidor arrancó correctamente al probarlo.

**Error de conexión a la base de datos**
Revisa tu `.env`. Si el servidor es remoto, `poolDb.js` usa SSL con `rejectUnauthorized: false`; si tu PostgreSQL local no tiene SSL activado, ajusta o quita la opción `ssl` en `poolDb.js`.

**Las invitaciones no llegan o los enlaces no abren**
- Verifica `EMAIL_USER` y `EMAIL_PASS` (Gmail requiere contraseña de aplicación).
- Los enlaces del correo están fijos a `https://localhost:8443`, así que solo funcionan desde la misma máquina donde corre el servidor. Cambia la URL en `utils/emailService.js` si lo despliegas.

**Puerto ocupado**
Los puertos `8443` y `8082` están definidos directamente en `app.js`. Cámbialos ahí si es necesario.

## Documentación del código (JSDoc)

```bash
npm run docs
```

Genera la documentación en `docs/` (ignorada por git) a partir de `app.js`, `controladores`, `dao`, `routes` y `public/js`.

## Estructura del proyecto

```
Proyecto-SCRUM/
├── app.js                  # Servidor Express + HTTPS + Socket.IO
├── poolDb.js               # Pool de conexiones a PostgreSQL
├── certs/                  # Certificados HTTPS autofirmados
├── routes/                 # Definición de rutas de la API
├── controladores/          # Lógica de negocio (incluye servidores Socket.IO:
│                           #   planningPokerServer, asignacionTareasServer)
├── dao/                    # Acceso a datos (consultas SQL)
├── utils/                  # emailService, fileSystemHelper
├── database/migrations/    # Migraciones SQL
├── public/                 # Frontend estático
│   ├── html/               # Pantallas y modales
│   ├── css/
│   ├── js/
│   ├── img/
│   └── evidencias/         # Archivos subidos por historia (se crea automáticamente)
├── almacenamiento/         # Material general del proyecto (se crea al subir; ignorado por git)
├── clases/, middleware/    # Carpetas reservadas (actualmente vacías)
└── jsdoc.json
```

## Rutas principales de la API

| Prefijo | Recurso |
|---|---|
| `/usuarios` | Registro, login, progreso de capacitación |
| `/proyectos` | Proyectos e invitaciones |
| `/historias`, `/epicas` | Historias de usuario y épicas (incluye `/historias/evidencias/...`) |
| `/sprints` | Sprints y burndown |
| `/reuniones`, `/impedimentos` | Reuniones e impedimentos |
| `/registro-tiempos` | Registro de tiempos |
| `/grupos`, `/api/mensajes` | Grupos y mensajería |
| `/modulos`, `/secciones` | Capacitación |
| `/material-general` | Material adicional del proyecto |

## Pruebas

Aún no hay pruebas automatizadas (`npm test` solo muestra un mensaje de error por defecto).

## Licencia

ISC (según `package.json`).
