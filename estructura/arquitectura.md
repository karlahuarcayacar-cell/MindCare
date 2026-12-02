# Arquitectura de MindCare

## Visión general

MindCare está formado por dos piezas independientes:

1. **App iOS** en Swift/UIKit, orientada al usuario final.
2. **Backend REST** en Spring Boot/Java 21, encargado de autenticación, persistencia y lógica de negocio.

La base de datos es **Cloud Firestore**, administrada desde el backend con el SDK de administrador de Firebase.

La app ya consume la API para autenticación, perfil, ánimo, notas, tareas y estadísticas: guarda el JWT en el Keychain y usa `APIService` con `URLSession`. `UserDefaults` queda solo para el usuario local y las preferencias (como el recordatorio). El chat todavía llama a Gemini directamente desde la app.

## Estado actual

```
┌─────────────────────────────────────────────────────┐
│                App iOS (Swift / UIKit)              │
│                                                     │
│  LoginViewController      WelcomeViewController     │
│  HomeViewController       DiaryViewController       │
│  ChatViewController       ExercisesViewController   │
│  EmergencyViewController  ProfileViewController     │
│                                                     │
│  APIService      ───────►  Backend REST (HTTP)      │
│      └─ JWT en Keychain                             │
│  StorageService  ───────►  UserDefaults (usuario y  │
│                            preferencias locales)    │
│  GeminiService   ───────►  Google Gemini API        │
└─────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────┐
│           Backend (Spring Boot / Java 21)           │
│                                                     │
│  Controller  ──►  Service  ──►  Repository          │
│                                     │               │
│                                     ▼               │
│                          Firebase Admin SDK         │
│                                     │               │
│                                     ▼               │
│                            Cloud Firestore          │
└─────────────────────────────────────────────────────┘
```

`APIService` ya existe en la app; el endpoint de chat en el backend sigue pendiente.

## Arquitectura integrada y objetivo

```
┌──────────────────────┐   HTTP + JSON + JWT    ┌──────────────────────┐
│      App iOS         │ ─────────────────────► │   Backend REST       │
│  APIService + JWT    │ ◄───────────────────── │   Spring Boot        │
│  Keychain (token)    │                        └──────────┬───────────┘
└──────────────────────┘                                   │
                                                           ▼
                                                ┌──────────────────────┐
                                                │   Cloud Firestore    │
                                                └──────────────────────┘
                                                           ▲
                                                           │
                                                ┌──────────────────────┐
                                                │ Gemini API (proxy)   │
                                                └──────────────────────┘
```

Cambios completados:

1. Crear `APIService.swift` con `URLSession` y llamadas a los endpoints existentes.
2. Guardar el token JWT en el Keychain (no en UserDefaults).
3. Reemplazar el acceso local a ánimos, notas y tareas por llamadas a la API.

Cambios pendientes:

4. Agregar `/api/chat` en el backend para no exponer la API key de Gemini en la app.
5. Mover ejercicios y números de emergencia a endpoints o dejarlos como contenido estático versionado.
6. Configurar HTTPS y una URL de producción para la API.

## Capas del backend

El backend sigue una arquitectura en capas simples:

```
src/main/java/pe/mindcare/
├── config/       Configuración de Firebase y Spring Security
├── controller/   Exposición de endpoints REST
├── dto/          Contratos de entrada y salida (request / response)
├── entity/       Modelo de dominio
├── enums/        Enumeraciones (Role)
├── exception/    Excepciones de negocio y manejador global
├── repository/   Acceso a Firestore
├── security/     JWT: filtro, servicio y entry point
└── service/      Reglas de negocio
```

### Responsabilidades

| Capa | Clase | Responsabilidad |
|---|---|---|
| Controller | `AuthController` | Registro e inicio de sesión |
| Controller | `UserController` | Perfil y estadísticas |
| Controller | `MoodController` | CRUD de ánimo |
| Controller | `NoteController` | CRUD de notas |
| Controller | `TaskController` | CRUD de tareas |
| Service | `AuthService` | Normalización de email, validación de duplicados, hash y emisión de JWT |
| Service | `UserService` | Perfil, actualización de nombre y cálculo de estadísticas |
| Service | `MoodService` | Alta, listado y borrado de ánimos |
| Service | `NoteService` | Alta, listado, edición y borrado de notas |
| Service | `TaskService` | Alta, edición, toggle diario y borrado de tareas |
| Repository | `UserRepository` | Colección `users` |
| Repository | `MoodRepository` | Colección `moods` |
| Repository | `NoteRepository` | Colección `notes` |
| Repository | `TaskRepository` | Colección `tasks` |
| Security | `JwtService` | Generar y validar tokens |
| Security | `JwtAuthenticationFilter` | Autenticar cada request con el token |
| Security | `RestAuthenticationEntryPoint` | Responder 401 en JSON |
| Exception | `GlobalExceptionHandler` | Respuestas de error uniformes |
| Config | `FirebaseConfig` | Inicializar FirebaseApp y Firestore |
| Config | `SecurityConfig` | Reglas de acceso, BCrypt y CORS |

### Flujo de una petición autenticada

```
Cliente
  │  Authorization: Bearer <token>
  ▼
JwtAuthenticationFilter
  │  1. Lee el header
  │  2. Valida firma y expiración (JwtService)
  │  3. Extrae el userId (claim sub)
  │  4. Carga el usuario desde Firestore
  │  5. Deja la autenticación en el SecurityContext
  ▼
Controller
  │  Recibe userId con @AuthenticationPrincipal
  ▼
Service
  │  Aplica reglas de negocio y validación de propiedad
  ▼
Repository
  │  Lee/escribe en Firestore con Firebase Admin SDK
  ▼
Firestore
```

Si el token falta o no es válido, `RestAuthenticationEntryPoint` responde `401` con JSON. Las excepciones de negocio (`NotFoundException`, `ConflictException`, etc.) son capturadas por `GlobalExceptionHandler`, que devuelve `ApiErrorResponse`.

## Estructura de la app iOS

La app está en `front-end/MindCare/` (proyecto Xcode) y su código fuente en `front-end/MindCare/MindCare/`:

```
front-end/
└── MindCare/
    ├── MindCare.xcodeproj
    └── MindCare/
        ├── AppDelegate.swift
        ├── SceneDelegate.swift
        ├── Models/
        │   ├── Usder.swift        # struct User (nombre y email)
        │   ├── Emotion.swift      # rating 1..5 + fecha + nota
        │   └── DiaryItems.swift   # Note y TaskItem
        ├── Services/
        │   ├── APIService.swift       # URLSession, DTOs, JWT en Keychain
        │   ├── StorageService.swift   # Usuario y preferencias en UserDefaults
        │   ├── GeminiService.swift    # Llamada HTTP directa a Gemini
        │   └── HomeViewController.swift
        └── Controllers/
            ├── LoginViewController.swift
            ├── WelcomeViewController.swift
            ├── HomeViewController.swift (real: en Services/)
            ├── DiaryViewController.swift
            ├── ChatViewController.swift
            ├── ExercisesViewController.swift
            ├── EmergencyViewController.swift
            └── ProfileViewController.swift
```

Nota: `HomeViewController.swift` está físicamente dentro de `Services/` aunque es un controlador de pantalla; conviene moverlo a `Controllers/` en una futura reorganización.

### Patrones usados en la app

- **UI programática**: no se usan storyboards salvo `LaunchScreen`.
- **Singleton**: `APIService.shared`, `StorageService.shared` y `GeminiService.shared`.
- **Red**: `APIService` centraliza las peticiones, el `Authorization: Bearer` y el manejo de errores; el token vive en el Keychain.
- **Persistencia**: los datos de bienestar se guardan en Firestore vía API; en `UserDefaults` solo quedan el usuario y las preferencias.
- **Navegación**: `UINavigationController` con pushes manuales.
- **Alertas**: `UIAlertController` para crear/editar notas y tareas.
- **Notificaciones**: `UNUserNotificationCenter` para el recordatorio diario.
- **Chat**: `UITableView` con celdas de burbuja, entrada inferior y banner de crisis.

## Decisiones técnicas

| Decisión | Motivo |
|---|---|
| JWT sin estado | No se guardan sesiones en servidor; escala simple y adecuada para API móvil |
| BCrypt | Hash lento y con sal para contraseñas |
| Firestore en lugar de SQL | Menos infraestructura, sincronización administrada y rápida puesta en marcha |
| Firebase Admin SDK | El backend controla el acceso y las reglas de seguridad del cliente no aplican |
| DTO separados de entidades | Evita exponer `passwordHash` y permite validar la entrada |
| IDs UUID como identificadores de documento | Sin colisiones y generación en servidor |
| Fechas como `Instant` + conversión a `Date` | Tipos nativos de Firestore, serialización ISO-8601 en JSON |
| Ordenamiento en memoria | Evita índices compuestos en Firestore para este volumen |
| Zona `America/Lima` | El concepto "hecho hoy" de las tareas usa la hora local del usuario |

## Deuda técnica identificada

- La app no se comunica con el backend.
- La API key de Gemini está embebida en el código de la app.
- No hay capa de red en iOS (`APIService`) ni manejo de token.
- El token JWT ya vive en el Keychain; en `UserDefaults` solo quedan el usuario y las preferencias.
- No hay endpoints de chat, ejercicios ni emergencia en el backend.
- No hay tests funcionales del backend (solo un test de contexto deshabilitado).
- El rol `ADMIN` existe pero no se usa.
- `HomeViewController.swift` está en la carpeta equivocada.
- `CORS` está abierto a cualquier origen en desarrollo.
- Existe un secreto JWT por defecto en `application.properties` (solo para desarrollo).
