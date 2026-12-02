# Base de datos

## Tecnología

MindCare usa **Cloud Firestore**, una base de datos NoSQL orientada a documentos de Firebase/Google Cloud.

Características relevantes para el proyecto:

- No requiere servidor propio ni migraciones.
- Los datos se organizan en colecciones y documentos.
- Los documentos son similares a JSON (mapas de campos).
- El backend accede mediante el **Firebase Admin SDK**, que se salta las reglas de seguridad del cliente.
- La app iOS no usa el SDK de Firestore; accede a los datos a través del backend.

## Proyecto de Firebase

| Dato | Valor |
|---|---|
| Proyecto | El configurado en `firebase-service-account.json` |
| Base de datos | Firestore en modo nativo |
| Autenticación del backend | Cuenta de servicio (clave JSON) |
| Regiones | Se elige al crear la base; no se puede cambiar después |

Para crear la base:

1. Firebase Console -> **Bases de datos y almacenamiento** -> **Firestore**.
2. **Crear base de datos** -> edición **Standard**.
3. Elegir región (por ejemplo `southamerica-east1`).
4. Modo **Producción** (el backend ignora las reglas con el Admin SDK).

## Colecciones

### `users`

Documento: `users/{userId}` donde `userId` es un UUID generado por el backend.

| Campo | Tipo | Descripción |
|---|---|---|
| `name` | string | Nombre visible (máx. 80) |
| `email` | string | Email normalizado a minúsculas; único por lógica de aplicación |
| `passwordHash` | string | Hash BCrypt de la contraseña |
| `role` | string | `USER` o `ADMIN` |
| `createdAt` | timestamp | Fecha de registro |

Ejemplo:

```json
{
  "name": "Karla",
  "email": "karla@test.com",
  "passwordHash": "$2a$10$...",
  "role": "USER",
  "createdAt": "2026-12-01T22:59:02Z"
}
```

Notas:

- La unicidad del email se comprueba en `AuthService` antes de guardar; Firestore no tiene restricciones únicas.
- El hash nunca se devuelve en las respuestas (los DTO no lo incluyen).
- No existe todavía eliminación de usuarios ni borrado en cascada.

### `moods`

Documento: `moods/{moodId}`.

| Campo | Tipo | Descripción |
|---|---|---|
| `userId` | string | ID del propietario |
| `rating` | number | Entero de 1 a 5 |
| `note` | string o null | Comentario opcional (máx. 500) |
| `createdAt` | timestamp | Fecha del registro |

### `notes`

Documento: `notes/{noteId}`.

| Campo | Tipo | Descripción |
|---|---|---|
| `userId` | string | ID del propietario |
| `text` | string | Texto de la nota (máx. 2000) |
| `createdAt` | timestamp | Fecha de creación |
| `updatedAt` | timestamp | Última edición |

### `tasks`

Documento: `tasks/{taskId}`.

| Campo | Tipo | Descripción |
|---|---|---|
| `userId` | string | ID del propietario |
| `title` | string | Título (máx. 120) |
| `lastDone` | timestamp o null | Última vez completada |
| `createdAt` | timestamp | Fecha de creación |

`doneToday` no se guarda: se calcula en el backend comparando `lastDone` con la fecha actual en `America/Lima`.

## Relación con las entidades Java

| Entidad | Colección | Notas |
|---|---|---|
| `User` | `users` | El ID del documento es el `id` de la entidad |
| `MoodEntry` | `moods` | Se agrega `userId` |
| `Note` | `notes` | Se agrega `userId` |
| `TaskItem` | `tasks` | Se agrega `userId` |

El mapeo se hace manualmente en los repositorios (`toUser`, `toMood`, `toNote`, `toTask`). No se usa JPA ni Hibernate.

## Consultas utilizadas

| Consulta | Uso |
|---|---|
| Documento por ID | `users/{id}`, `moods/{id}`, `notes/{id}`, `tasks/{id}` |
| `whereEqualTo("email", email)` | Login y verificación de duplicados |
| `whereEqualTo("userId", userId)` | Listar ánimos, notas y tareas del usuario |

Firestore crea índices automáticos para campos individuales, por lo que estas consultas no requieren índices compuestos. El orden (más reciente primero, etc.) se aplica en memoria en Java después de leer los documentos; no se usa `orderBy` en las consultas.

## Fechas y zonas horarias

- Las entidades usan `java.time.Instant`.
- `FirestoreSupport` convierte `Instant` a `java.util.Date` (tipo timestamp de Firestore) y viceversa.
- La serialización JSON usa ISO-8601 en UTC.
- El concepto "hecho hoy" de las tareas usa `America/Lima` (`TaskResponse`).

## Seguridad de la base

El backend usa una cuenta de servicio con permisos de administrador, por lo que las reglas de Firestore no lo afectan. Como la app no escribe directo en Firestore, se recomienda denegar el acceso desde clientes:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

Si en el futuro la app usa el SDK de Firestore directamente, habría que escribir reglas por propietario (`request.auth.uid == resource.data.userId`).

## Datos locales de la app

Con la integración activa, el dispositivo solo conserva datos mínimos:

| Almacenamiento | Clave | Contenido |
|---|---|---|
| Keychain | `jwt` | Token de sesión |
| `UserDefaults` | `user` | Nombre y email |
| `UserDefaults` | `reminderEnabled` | Booleano del recordatorio |

Los ánimos, notas y tareas ya no se guardan localmente: son la fuente de verdad en Firestore y se consultan mediante la API. `StorageService.clearAll()` también elimina las claves antiguas (`emotions`, `notes`, `tasks`) si existieran de versiones previas.

## Respaldo y mantenimiento

- Firestore se respalda desde Google Cloud (exportaciones administradas).
- En el plan Spark no hay backups automáticos programados.
- Para inspeccionar datos: Firebase Console -> Firestore -> seleccionar la colección.
- No hay scripts de migración ni datos semilla en el repositorio.
- Para un entorno de pruebas se recomienda un proyecto de Firebase separado.

## Diferencias con un modelo relacional

Este proyecto **no usa MySQL ni tablas**. Si en el futuro se migrara a SQL, el modelo equivalente sería:

```
users (id PK, name, email UNIQUE, password_hash, role, created_at)
moods (id PK, user_id FK, rating, note, created_at)
notes (id PK, user_id FK, text, created_at, updated_at)
tasks (id PK, user_id FK, title, last_done, created_at)
```

Con índices en `users.email` y en las claves foráneas `user_id`.
