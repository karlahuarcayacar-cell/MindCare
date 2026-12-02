# API REST de MindCare

## Información general

| Dato | Valor |
|---|---|
| URL base (desarrollo) | `http://localhost:8080` |
| Formato | JSON (`application/json`) |
| Autenticación | `Authorization: Bearer <token JWT>` |
| Codificación | UTF-8 |
| Versionado | No implementado |

> La app iOS ya consume estos endpoints a través de `APIService` (login, perfil, ánimo, notas, tareas y estadísticas). El chat con Gemini todavía se llama directamente desde la app.

## Convenciones

- Las rutas públicas son `/api/auth/**` y `/error`.
- Cualquier otra ruta exige un JWT válido.
- Los errores tienen siempre la misma forma:

```json
{
  "timestamp": "2026-12-01T22:59:02.210104600Z",
  "status": 400,
  "error": "Bad Request",
  "message": "Datos inválidos.",
  "path": "/api/auth/register",
  "fieldErrors": {
    "password": "La contraseña debe tener entre 8 y 72 caracteres."
  }
}
```

- Los IDs son cadenas UUID generadas en el servidor.
- Las fechas se serializan en ISO-8601 (UTC).
- El token JWT incluye los claims `sub` (id de usuario), `email`, `role`, `iat` y `exp`.
- Duración del token: 24 horas por defecto (`app.jwt.expiration-ms`, configurable).

## Autenticación

### POST `/api/auth/register`

Crea una cuenta y devuelve un token listo para usar.

Cabeceras:
```
Content-Type: application/json
```

Cuerpo:
```json
{
  "name": "Karla",
  "email": "karla@test.com",
  "password": "12345678"
}
```

Validaciones:

| Campo | Regla |
|---|---|
| `name` | Obligatorio, máximo 80 caracteres |
| `email` | Obligatorio, formato válido, máximo 120 caracteres |
| `password` | Obligatorio, entre 8 y 72 caracteres |

Respuesta `201 Created`:
```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "tokenType": "Bearer",
  "expiresIn": 86400,
  "user": {
    "id": "ed70b8c3-7c60-4c16-b720-2628ad5300e7",
    "name": "Karla",
    "email": "karla@test.com",
    "role": "USER",
    "createdAt": "2026-12-01T22:59:02.210104600Z"
  }
}
```

Errores posibles:
- `400` datos inválidos (incluye `fieldErrors`).
- `409` ya existe una cuenta con ese correo.

El email se normaliza a minúsculas y sin espacios antes de guardarse.

### POST `/api/auth/login`

Valida credenciales y devuelve un token.

Cuerpo:
```json
{
  "email": "karla@test.com",
  "password": "12345678"
}
```

Respuesta `200 OK`: mismo cuerpo que el registro.

Errores posibles:
- `400` datos inválidos.
- `401` correo o contraseña incorrectos.

### Uso del token

```
Authorization: Bearer eyJhbGciOiJIUzI1NiJ9...
```

Si falta el header, el backend responde:

```json
{
  "timestamp": "2026-12-01T22:28:50Z",
  "status": 401,
  "error": "No autorizado",
  "message": "Debes enviar un token JWT válido.",
  "path": "/api/users/me"
}
```

## Usuarios

### GET `/api/users/me`

Devuelve el perfil del usuario autenticado.

```json
{
  "id": "ed70b8c3-7c60-4c16-b720-2628ad5300e7",
  "name": "Karla",
  "email": "karla@test.com",
  "role": "USER",
  "createdAt": "2026-12-01T22:59:02.210104600Z"
}
```

### PUT `/api/users/me`

Actualiza el nombre.

```json
{
  "name": "Karla Rojas"
}
```

Validación: `name` obligatorio, máximo 80 caracteres.

### GET `/api/users/me/stats`

Resumen calculado a partir de los datos del usuario.

```json
{
  "moodCount": 12,
  "averageRating": 3.8,
  "notesCount": 5,
  "tasksTotal": 4,
  "tasksDoneToday": 2
}
```

- `averageRating` se redondea a un decimal.
- `tasksDoneToday` usa la zona horaria `America/Lima`.

## Registros de ánimo

### GET `/api/moods`

Lista los registros del usuario autenticado, ordenados del más reciente al más antiguo.

```json
[
  {
    "id": "0b6f2e5c-1d5e-4b36-9a8a-3f6a1c2d4e5f",
    "rating": 4,
    "note": "Día tranquilo",
    "createdAt": "2026-12-01T18:30:00Z"
  }
]
```

### POST `/api/moods`

```json
{
  "rating": 4,
  "note": "Día tranquilo"
}
```

| Campo | Regla |
|---|---|
| `rating` | Obligatorio, entero entre 1 y 5 |
| `note` | Opcional, máximo 500 caracteres |

Respuesta `201 Created` con el registro creado. Una nota vacía se guarda como `null`.

### DELETE `/api/moods/{id}`

Elimina un registro propio. Respuesta `204 No Content`.
Si no existe o pertenece a otro usuario: `404`.

## Notas

### GET `/api/notes`

Lista las notas del usuario, de la más nueva a la más antigua.

```json
[
  {
    "id": "b3c8e1a2-9d4f-4a7b-8c21-0e5f6a7b8c9d",
    "text": "Hoy me sentí mejor después de caminar.",
    "createdAt": "2026-12-01T19:00:00Z",
    "updatedAt": "2026-12-01T19:00:00Z"
  }
]
```

### POST `/api/notes`

```json
{
  "text": "Hoy me sentí mejor después de caminar."
}
```

Validación: `text` obligatorio, máximo 2000 caracteres. Respuesta `201 Created`.

### PUT `/api/notes/{id}`

Mismo cuerpo que la creación. Actualiza el texto y `updatedAt`. Respuesta `200 OK`.

### DELETE `/api/notes/{id}`

Respuesta `204 No Content`. Si no existe o es de otro usuario: `404`.

## Mini tareas

### GET `/api/tasks`

```json
[
  {
    "id": "7f5d2c11-4b8a-4e9f-9c3a-1d2e3f4a5b6c",
    "title": "Respirar 1 minuto",
    "doneToday": false,
    "lastDone": null,
    "createdAt": "2026-12-01T17:00:00Z"
  }
]
```

`doneToday` es calculado: indica si `lastDone` cae en el día actual en `America/Lima`. Las tareas se reinician solas cada día.

### POST `/api/tasks`

```json
{
  "title": "Respirar 1 minuto"
}
```

Validación: `title` obligatorio, máximo 120 caracteres. Respuesta `201 Created`.

### PUT `/api/tasks/{id}`

```json
{
  "title": "Respirar 2 minutos"
}
```

### PATCH `/api/tasks/{id}/toggle`

Marca la tarea como hecha hoy o la desmarca (pone `lastDone` en `null`). No requiere cuerpo. Respuesta `200 OK`.

### DELETE `/api/tasks/{id}`

Respuesta `204 No Content`.

## Códigos de estado

| Código | Uso |
|---|---|
| `200` | Consulta o actualización correcta |
| `201` | Recurso creado |
| `204` | Recurso eliminado |
| `400` | Datos inválidos o cuerpo ilegible |
| `401` | Falta token, token inválido o credenciales incorrectas |
| `404` | El recurso no existe o no pertenece al usuario |
| `409` | Conflicto (email ya registrado) |
| `500` | Error inesperado (se registra en el log del servidor) |

## Ejemplos con cURL

Registro:

```bash
curl -X POST http://localhost:8080/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"name":"Karla","email":"karla@test.com","password":"12345678"}'
```

Login:

```bash
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"karla@test.com","password":"12345678"}'
```

Perfil:

```bash
curl http://localhost:8080/api/users/me \
  -H "Authorization: Bearer <TOKEN>"
```

Crear ánimo:

```bash
curl -X POST http://localhost:8080/api/moods \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <TOKEN>" \
  -d '{"rating":4,"note":"Día tranquilo"}'
```

Crear nota:

```bash
curl -X POST http://localhost:8080/api/notes \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <TOKEN>" \
  -d '{"text":"Hoy me sentí mejor."}'
```

Marcar tarea:

```bash
curl -X PATCH http://localhost:8080/api/tasks/<ID>/toggle \
  -H "Authorization: Bearer <TOKEN>"
```

## Endpoints pendientes

| Endpoint propuesto | Motivo |
|---|---|
| `POST /api/chat` | Evitar exponer la API key de Gemini en la app y guardar historial |
| `GET /api/exercises` | Servir los ejercicios de respiración desde el backend |
| `GET /api/emergency-lines` | Centralizar números de ayuda por país |
| `POST /api/auth/refresh` | Renovar token sin volver a iniciar sesión |
| `POST /api/auth/logout` | Revocar token |
| `PATCH /api/users/me/password` | Cambio de contraseña |
| `DELETE /api/users/me` | Eliminar cuenta |
| `GET /api/admin/**` | Panel de administración (rol ADMIN) |
