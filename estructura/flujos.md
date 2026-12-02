# Flujos de usuario

Este documento describe cómo se comporta cada pantalla de la app y los flujos del backend. Los datos de bienestar (ánimo, notas y tareas) se guardan en Firestore a través de la API; en el dispositivo solo quedan el usuario y las preferencias. El chat sigue llamando a Gemini directamente.

## 1. Inicio de la app

```
SceneDelegate
   │  ¿Hay JWT en Keychain y usuario guardado?
   ├── Sí -> WelcomeViewController
   └── No -> LoginViewController
                │  Iniciar sesión / Crear cuenta
                ▼
         POST /api/auth/login o /api/auth/register
                ▼
         Guarda JWT en Keychain + usuario en UserDefaults
                ▼
         WelcomeViewController ("Bienvenido <nombre>")
                ▼
         Botón "Empezar" -> HomeViewController
```

Observaciones:

- El login es real: valida correo, contraseña (mínimo 8 caracteres al registrarse) y muestra los errores del backend en español.
- Si una petición autenticada devuelve `401`, `APIService` borra el token y `SceneDelegate` vuelve al Login.
- Al cerrar sesión desde Perfil se borran el token y los datos locales, y se vuelve a `LoginViewController`.

## 2. Check-in de ánimo (Home)

```
HomeViewController
   │  Muestra saludo y "¿Cómo te sientes hoy?"
   │  El usuario toca de 1 a 5 estrellas
   ▼
updateMood(rating)  -> cambia carita y descripción
   ▼
POST /api/moods (APIService.createMood)
   │
   ├── rating >= 3: solo se guarda
   ├── rating <= 2: alerta con opciones
          ├── "Ejercicio"      -> ExercisesViewController
          ├── "Hablar con Gemini" -> ChatViewController
          └── "Ahora no"       -> cierra
   └── error de red: alerta "No se pudo conectar con el servidor"
```

Botones principales del Home:

| Botón | Acción |
|---|---|
| Ejercicios de respiración | Abre `ExercisesViewController` |
| Hablar con Gemini | Abre `ChatViewController` |
| Ayuda urgente (113) | Abre `EmergencyViewController` |
| Ver más | Lleva a `DiaryViewController` / `ProfileViewController` |

## 3. Diario (notas y mini tareas)

`DiaryViewController` tiene un `UISegmentedControl` con dos secciones:

### Notas

- Lista de notas con fecha.
- Botón `+` abre alerta para crear una nota.
- Tocar una nota permite editarla.
- Deslizar a la izquierda permite borrar.
- Las más nuevas aparecen primero.

### Mini tareas

- Lista con círculo/check.
- Botón `+` crea una tarea.
- Tocar una tarea la marca como hecha hoy o la desmarca.
- `isDoneToday` se calcula con `Calendar.current.isDateInToday`.
- Cabecera: "Hoy: X de Y completadas".
- Deslizar permite editar o borrar.

Persistencia: `APIService` contra `/api/notes` y `/api/tasks`; la app recarga las listas después de cada cambio.

## 4. Ejercicios de respiración

`ExercisesViewController` incluye tres ejercicios:

| Ejercicio | Fases |
|---|---|
| Contra la ansiedad (4-7-8) | Inhala 4 s, sostén 7 s, exhala 8 s |
| Contra los nervios (cuadrada) | Inhala 4 s, sostén 4 s, exhala 4 s, pausa 4 s |
| Para calmar la ira (4-6) | Inhala 4 s, exhala 6 s |

Comportamiento:

- Un círculo teal escala y se encoge según la fase.
- El texto central indica la fase actual.
- "Detener" cancela la animación.
- Salir de la pantalla detiene el ejercicio automáticamente.
- El bucle es infinito hasta que el usuario detiene o sale.

## 5. Chat con Gemini

`ChatViewController` es una conversación con un asistente de IA.

```
Usuario escribe -> sendTapped()
   │
   ├── ¿Texto vacío o respuesta en curso? -> se ignora
   ├── ¿Contiene palabra de riesgo? -> muestra banner "Ayuda urgente - Línea 113"
   │
   ▼
Se agrega el mensaje del usuario al historial
   ▼
GeminiService.send(history:)  (URLSession directa)
   │
   ├── error -> burbuja con mensaje de error
   └── éxito -> se agrega la respuesta del modelo
```

Detalles:

- El historial se mantiene en memoria mientras la pantalla está abierta.
- El prompt de sistema indica responder en español, con empatía y brevedad, sin diagnosticar, y recomendar ayuda profesional ante peligro.
- Palabras de riesgo detectadas: `suicid`, `quitarme la vida`, `matarme`, `acabar con todo`, `no quiero vivir`, `quiero morir`, `hacerme dano`, `cortarme`, `terminar con mi vida`, `no vale la pena vivir`.
- El banner de crisis abre el teléfono con el 113.
- La llamada a Gemini se hace hoy desde la app con una clave embebida (deuda de seguridad importante). Lo correcto es moverla al backend.

## 6. Ayuda urgente

`EmergencyViewController`:

1. Muestra un mensaje indicando que se llamará al 113.
2. En `viewDidAppear` abre `tel://113` automáticamente.

No consulta al backend ni valida permisos adicionales.

## 7. Perfil y ajustes

`ProfileViewController` es una tabla con cuatro secciones:

| Sección | Contenido |
|---|---|
| Perfil | Nombre del usuario (editable con `PUT /api/users/me`) |
| Tu resumen | Ánimos, promedio y tareas de hoy desde `GET /api/users/me/stats` |
| Ajustes | Recordatorio diario (8:00 pm) y línea de ayuda 113 |
| Datos | Borrar historial de ánimo y cerrar sesión |

### Recordatorio diario

```
Switch activado
   ▼
Solicita permiso de notificaciones
   ├── Concedido -> guarda reminderEnabled y programa UNCalendarNotificationTrigger (20:00)
   └── Denegado  -> revierte el switch y muestra alerta con instrucciones
```

### Borrado y sesión

- **Borrar historial de ánimo**: pide confirmación y elimina en el servidor todos los registros de ánimo del usuario (`GET` + `DELETE /api/moods/{id}`).
- **Cerrar sesión**: borra el JWT del Keychain, limpia el usuario local, cancela las notificaciones y vuelve al Login.

## 8. Flujos del backend

### Registro

```
POST /api/auth/register
   ▼
AuthService.register
   │  1. Normaliza el email (minúsculas, sin espacios)
   │  2. Verifica duplicado en Firestore (409 si existe)
   │  3. Cifra la contraseña con BCrypt
   │  4. Crea UUID, rol USER y createdAt
   │  5. Guarda en la colección users
   │  6. Genera JWT
   ▼
201 Created + AuthResponse
```

### Inicio de sesión

```
POST /api/auth/login
   ▼
AuthService.login
   │  1. Busca por email
   │  2. Compara contraseña con BCrypt
   │  3. Genera JWT
   ▼
200 OK + AuthResponse (o 401)
```

### Petición autenticada

```
Cliente -> Authorization: Bearer <token>
   ▼
JwtAuthenticationFilter
   │  Valida firma y expiración
   │  Carga usuario por sub
   │  Registra ROLE_<rol> en el SecurityContext
   ▼
Controller -> Service -> Repository -> Firestore
```

### Registro de ánimo

```
POST /api/moods
   ▼
MoodService.create
   │  Genera UUID, asigna userId del token
   │  Normaliza la nota (vacía -> null)
   ▼
MoodRepository.save -> Firestore (moods)
   ▼
201 Created
```

### Estadísticas

```
GET /api/users/me/stats
   ▼
UserService.getStats
   │  Lee moods, notas y tareas del usuario
   │  Calcula promedio, cantidad y tareas hechas hoy
   ▼
200 OK + StatsResponse
```

### Toggle de tarea

```
PATCH /api/tasks/{id}/toggle
   ▼
TaskService.toggle
   │  Verifica que la tarea sea del usuario
   │  ¿Hecha hoy? -> lastDone = null
   │  ¿No hecha?  -> lastDone = ahora
   ▼
200 OK + TaskResponse
```

## 9. Flujo de integración (implementado)

```
LoginViewController
   ▼
APIService.login(email, password)
   ▼
Guarda el JWT en Keychain
   ▼
WelcomeViewController -> HomeViewController
    ├── Crear ánimo   -> POST /api/moods
    ├── Ver notas     -> GET  /api/notes
    ├── Crear tarea   -> POST /api/tasks
    ├── Perfil        -> GET  /api/users/me y /api/users/me/stats
    └── Chat          -> Gemini API directo (pendiente: POST /api/chat)
```

El backend es la fuente de verdad de ánimos, notas, tareas y estadísticas. Queda pendiente mover el chat al backend para no exponer la API key de Gemini en la app.
