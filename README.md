# MindCare

Aplicación iOS de acompañamiento emocional con backend REST.

MindCare es una app móvil desarrollada en Swift (UIKit) junto a un backend en Spring Boot y Firebase Firestore. Permite registrar el estado de ánimo del día, escribir notas en un diario personal, gestionar mini tareas diarias, practicar ejercicios de respiración guiada y conversar con un asistente de IA (Gemini). Incluye además acceso directo a la línea de ayuda 113 de Perú y detección de frases de riesgo en el chat.

## ¿Qué problema resuelve?

Cuidar la salud mental requiere constancia, y muchas personas no tienen una forma simple y sin fricción de registrar cómo se sienten, ordenar sus pensamientos o calmarse en un momento de ansiedad. MindCare concentra esas herramientas en una sola app:

- Registrar el ánimo en segundos (1 a 5 estrellas).
- Escribir notas y pequeñas tareas para el día.
- Guiar ejercicios de respiración con animación.
- Ofrecer conversación de apoyo con IA.
- Derivar a ayuda profesional o de emergencia cuando sea necesario.

> MindCare es un acompañante de bienestar y **no reemplaza** la atención de un profesional de la salud mental. En caso de peligro, llama al **113**.

## Características

| Característica | Descripción | Estado |
|---|---|---|
| Registro de ánimo | Valoración diaria de 1 a 5 estrellas con carita y mensaje | En la app |
| Diario personal | Notas con fecha, edición y eliminación | En la app |
| Mini tareas | Tareas diarias que se reinician cada día | En la app |
| Ejercicios de respiración | 4-7-8, cuadrada 4-4-4-4 y exhalación larga 4-6 | En la app |
| Chat con IA | Conversación con Gemini y banner de ayuda ante frases de riesgo | En la app (llamada directa) |
| Ayuda urgente | Botón y marcado automático del 113 | En la app |
| Recordatorio diario | Notificación local a las 8:00 pm | En la app |
| Perfil y resumen | Nombre, promedio de ánimo, tareas y borrado de datos | En la app |
| Autenticación | Registro e inicio de sesión con JWT y BCrypt | En uso por la app |
| API de bienestar | Ánimo, notas, tareas, perfil y estadísticas | En uso por la app |
| Persistencia en la nube | Firebase Firestore mediante Admin SDK | En uso por la app |
| Integración app - backend | Login con JWT, perfil, ánimo, notas, tareas y estadísticas vía API | Completo |
| Chat a través del backend | Hoy la app llama a Gemini directamente | Pendiente |
| Pruebas automatizadas | Solo existe un test de contexto deshabilitado | Pendiente |
| Panel administrador | Existe el rol ADMIN, sin endpoints | Pendiente |

## Arquitectura

La app consume la API REST con un JWT guardado en el Keychain. El chat sigue llamando a Gemini directamente desde la app (pendiente de moverlo al backend).

```
┌──────────────────────────────────────────────┐
│              App iOS (Swift / UIKit)         │
│                                              │
│  Login · Home · Diario · Chat · Ejercicios · │
│  Emergencia · Perfil                         │
│                                              │
│  APIService    ->  Backend REST (JWT)        │
│  GeminiService ->  Google Gemini API        │
│  StorageService -> UserDefaults (usuario y  │
│                     preferencias locales)    │
└──────────────────────────────────────────────┘

┌──────────────────────────────────────────────┐
│         Backend (Spring Boot / Java 21)      │
│                                              │
│  Controller -> Service -> Repository ->      │
│  Firebase Admin SDK -> Cloud Firestore       │
│                                              │
│  Seguridad: JWT + BCrypt + roles             │
└──────────────────────────────────────────────┘
```

Objetivo a futuro:

```
App iOS (APIService + JWT)  ->  Backend REST  ->  Cloud Firestore
                                   |
                                   +->  Gemini API (proxy del chat)
```

El detalle completo está en [estructura/arquitectura.md](estructura/arquitectura.md).

## Stack tecnológico

### App iOS
- Swift 5 + UIKit (interfaz programática)
- Xcode (mínimo iOS 15)
- URLSession para consumir la API REST y Gemini
- Keychain para el token JWT
- UserDefaults solo para el usuario y las preferencias locales
- UserNotifications para el recordatorio diario

### Backend
- Java 21 + Spring Boot 4.1.1
- Spring Web MVC
- Spring Security + JWT (JJWT 0.12.6)
- Bean Validation
- Firebase Admin SDK 9.9.0
- Lombok
- Maven (wrapper incluido)

### Base de datos
- Cloud Firestore (NoSQL, modo nativo)
- Colecciones: `users`, `moods`, `notes`, `tasks`

### Inteligencia artificial
- Google Gemini API (hoy consumida directamente desde la app)

## Estructura del proyecto

```
proyecto de DAM-2/
├── front-end/
│   └── MindCare/                 # Proyecto Xcode
│       ├── MindCare.xcodeproj
│       └── MindCare/             # Código fuente de la app
│           ├── Controllers/      # Welcome, Login, Home, Diary, Chat,
│           │                     # Exercises, Emergency, Profile
│           ├── Models/           # User, Emotion, Note, TaskItem
│           ├── Services/         # APIService, StorageService, GeminiService
│           └── Assets.xcassets
├── back-end/
│   └── MindCare/                 # API REST (Spring Boot)
│       ├── src/main/java/pe/mindcare/
│       │   ├── config/           # FirebaseConfig, SecurityConfig
│       │   ├── controller/       # Auth, User, Mood, Note, Task
│       │   ├── dto/              # request / response
│       │   ├── entity/           # User, MoodEntry, Note, TaskItem
│       │   ├── enums/            # Role
│       │   ├── exception/        # Manejo global de errores
│       │   ├── repository/       # Acceso a Firestore
│       │   ├── security/         # JWT (filtro, servicio, entry point)
│       │   └── service/          # Lógica de negocio
│       └── src/main/resources/
│           └── application.properties
└── estructura/                   # Documentación técnica
```

## Requisitos previos

| Herramienta | Versión | Verificación |
|---|---|---|
| Java (Temurin) | 21 | `java -version` |
| Maven | 3.9+ (o usar `mvnw`) | `mvn --version` |
| Cuenta Firebase | Proyecto con Firestore | Firebase Console |
| Xcode | 15+ (solo macOS) | IDE |
| Postman (opcional) | Actual | Para probar la API |

La app solo puede compilarse en macOS porque es un proyecto Xcode.

## Instalación rápida

### 1. Backend

Antes necesitas:

1. Habilitar la **API de Cloud Firestore** en Google Cloud.
2. Crear la base de datos en Firebase Console.
3. Generar la clave de servicio de Firebase (solo la usa el backend):
   - En Firebase Console abre **Configuración del proyecto** (⚙) → **Cuentas de servicio** → **Generar nueva clave privada**.
   - Se descarga un archivo `.json`; renómbralo exactamente como `firebase-service-account.json`.
   - Colócalo dentro de `back-end\MindCare\src\main\resources\` (esa carpeta ya existe; no hay que crearla).
   - Verifica que contenga `project_id`, `client_email` y `private_key`. No lo subas a GitHub: ya está en `.gitignore`.
4. Definir la variable de entorno `JWT_SECRET` con una clave Base64 de al menos 32 bytes. Sin ella el backend no arranca.

Genera el secreto una vez y guárdalo:

```powershell
$bytes = New-Object byte[] 48
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
[Convert]::ToBase64String($bytes)
```

Luego expórtalo y arranca:

```powershell
$env:JWT_SECRET = "<pega-aqui-la-clave-generada>"
cd "back-end\MindCare"
.\mvnw.cmd spring-boot:run
```

`$env:JWT_SECRET` solo aplica a esa terminal; si usas IntelliJ o Eclipse, agrégalo en la configuración de ejecución. No guardes el secreto real en `application.properties` ni lo subas al repositorio.

La guía paso a paso está en [estructura/instalacion.md](estructura/instalacion.md).

### 2. App iOS

1. Arranca el backend (paso anterior).
2. Abre `front-end/MindCare/MindCare.xcodeproj` en Xcode.
3. Selecciona un simulador.
4. Ejecuta con Run: la app abre en Login y permite crear una cuenta o iniciar sesión.

La app necesita el backend encendido porque ánimos, notas, tareas, perfil y estadísticas viven en Firestore. La URL está en `APIService.swift` (`http://localhost:8080`, válida para el simulador). Para un iPhone físico debes cambiarla por la IP LAN de la computadora y ajustar la excepción ATS.

## API REST

Base URL en desarrollo: `http://localhost:8080`

| Método | Endpoint | Descripción |
|---|---|---|
| POST | `/api/auth/register` | Registro de usuario |
| POST | `/api/auth/login` | Inicio de sesión (devuelve JWT) |
| GET | `/api/users/me` | Perfil del usuario autenticado |
| PUT | `/api/users/me` | Actualizar nombre |
| GET | `/api/users/me/stats` | Estadísticas del usuario |
| GET | `/api/moods` | Listar registros de ánimo |
| POST | `/api/moods` | Crear registro de ánimo |
| DELETE | `/api/moods/{id}` | Eliminar registro de ánimo |
| GET | `/api/notes` | Listar notas |
| POST | `/api/notes` | Crear nota |
| PUT | `/api/notes/{id}` | Actualizar nota |
| DELETE | `/api/notes/{id}` | Eliminar nota |
| GET | `/api/tasks` | Listar tareas |
| POST | `/api/tasks` | Crear tarea |
| PUT | `/api/tasks/{id}` | Actualizar título |
| PATCH | `/api/tasks/{id}/toggle` | Marcar/desmarcar como hecha hoy |
| DELETE | `/api/tasks/{id}` | Eliminar tarea |

Todas las rutas salvo `/api/auth/**` requieren el header:

```
Authorization: Bearer <token>
```

Referencia completa con ejemplos: [estructura/api.md](estructura/api.md).

## Seguridad

- Contraseñas cifradas con BCrypt.
- Autenticación sin estado mediante JWT (24 horas por defecto); la app lo guarda en el Keychain.
- Roles definidos: `USER` y `ADMIN` (los endpoints de administración aún no existen).
- Acceso horizontal validado en los servicios: cada usuario solo ve y modifica sus propios datos.
- Al recibir un `401`, la app borra el token y vuelve al Login.
- Credenciales de Firebase y secreto JWT fuera del repositorio (variables de entorno o archivo ignorado por Git).

Detalle completo: [estructura/seguridad.md](estructura/seguridad.md).

> Importante antes de publicar en GitHub: `GeminiService.swift` contiene una API key de Gemini embebida en el código. Debes rotarla, quitarla del repositorio y mover la llamada al backend. Nunca subas `firebase-service-account.json` ni secretos JWT.

## Estado del proyecto

| Módulo | Estado |
|---|---|
| App iOS (pantallas y funciones) | Completo |
| Backend REST (auth, perfil, ánimo, notas, tareas) | Completo |
| Persistencia en Firestore | Completo |
| Seguridad JWT + BCrypt | Completo |
| Integración app iOS - backend | Completo (auth, perfil, ánimo, notas, tareas, estadísticas) |
| Chat con Gemini a través del backend | Pendiente |
| Endpoints de ejercicios y emergencia | Pendiente |
| Cambio de contraseña / refresh token / logout | Pendiente |
| Panel administrador | Pendiente |
| Tests automatizados | Pendiente |

## Documentación

- [Arquitectura](estructura/arquitectura.md)
- [API REST](estructura/api.md)
- [Flujos de usuario](estructura/flujos.md)
- [Base de datos](estructura/base-datos.md)
- [Instalación](estructura/instalacion.md)
- [Seguridad](estructura/seguridad.md)

## Licencia

Proyecto académico desarrollado para el ciclo DAM-2. Uso educativo.
