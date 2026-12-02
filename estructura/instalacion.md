# Guía de instalación

## Requisitos previos

| Herramienta | Versión mínima | Verificación |
|---|---|---|
| Java (Temurin) | 21 | `java -version` |
| Maven | 3.9+ o usar el wrapper | `mvn --version` |
| Cuenta de Firebase | Proyecto con Firestore | Firebase Console |
| Xcode | 15+ (solo macOS) | App Store |
| Postman (opcional) | Actual | Para probar la API |
| Git | 2.x (opcional) | `git --version` |

La app iOS solo se puede compilar en macOS. El backend funciona en Windows, macOS o Linux.

## 1. Obtener el proyecto

```bash
git clone <URL_DEL_REPOSITORIO>
cd "proyecto de DAM-2"
```

Si ya tienes la carpeta localmente, ubícate en la raíz del proyecto.

## 2. Configurar Firebase

### 2.1 Crear el proyecto

1. Entra a [console.firebase.google.com](https://console.firebase.google.com).
2. Crea un proyecto (o usa uno existente).

### 2.2 Habilitar Firestore

1. En Google Cloud, habilita la API de Cloud Firestore:
   `https://console.developers.google.com/apis/api/firestore.googleapis.com/overview?project=TU_PROJECT_ID`
2. En Firebase Console -> **Bases de datos y almacenamiento** -> **Firestore**.
3. Pulsa **Crear base de datos**.
4. Edición **Standard**, elige una región (por ejemplo `southamerica-east1`).
5. Modo **Producción**.

> Si la API no está habilitada, el backend arranca pero responde `500` con `PERMISSION_DENIED: Cloud Firestore API has not been used...`.

### 2.3 Generar la clave de servicio

1. Firebase Console -> engranaje **Configuración del proyecto**.
2. Pestaña **Cuentas de servicio**.
3. **Generar nueva clave privada** -> **Generar clave**.
4. Se descarga un archivo `*.json`.

Renómbralo y colócalo en:

```
back-end/MindCare/src/main/resources/firebase-service-account.json
```

Verifica que el archivo tenga `project_id`, `client_email` y `private_key`.

**Nunca subas este archivo a Git.** Ya está incluido en `.gitignore`.

## 3. Variables de entorno del backend

`application.properties` no contiene secretos; toma la configuración sensible del entorno:

```properties
spring.application.name=MindCare
server.port=8080

app.jwt.secret=${JWT_SECRET}
app.jwt.expiration-ms=${JWT_EXPIRATION_MS:86400000}

firebase.credentials=${FIREBASE_CREDENTIALS:classpath:firebase-service-account.json}
```

`JWT_SECRET` es obligatorio: sin esa variable el backend no arranca. Debe ser una clave codificada en Base64 que represente al menos 32 bytes, porque `JwtService` usa `Decoders.BASE64.decode`. Genera una con PowerShell:

```powershell
$bytes = New-Object byte[] 48
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
[Convert]::ToBase64String($bytes)
```

Guarda el resultado y expórtalo antes de arrancar. PowerShell:

```powershell
$env:JWT_SECRET = "<pega-aqui-la-clave-generada>"
$env:JWT_EXPIRATION_MS = "86400000"
$env:FIREBASE_CREDENTIALS = "classpath:firebase-service-account.json"
```

Bash:

```bash
export JWT_SECRET="<pega-aqui-la-clave-generada>"
export JWT_EXPIRATION_MS="86400000"
export FIREBASE_CREDENTIALS="classpath:firebase-service-account.json"
```

`JWT_EXPIRATION_MS` y `FIREBASE_CREDENTIALS` tienen valores por defecto; solo necesitas cambiarlos para producción. Si usas IntelliJ o Eclipse, define `JWT_SECRET` en la configuración de ejecución.

## 4. Ejecutar el backend

Windows:

```powershell
cd "back-end\MindCare"
.\mvnw.cmd spring-boot:run
```

macOS / Linux:

```bash
cd back-end/MindCare
./mvnw spring-boot:run
```

Espera el mensaje:

```
Started MindCareApplication
Tomcat started on port 8080 (http)
```

La API queda en `http://localhost:8080`.

## 5. Verificar la API con Postman

### 5.1 Registro

```
POST http://localhost:8080/api/auth/register
Content-Type: application/json
```

```json
{
  "name": "Karla",
  "email": "karla@test.com",
  "password": "12345678"
}
```

Debe responder `201 Created` con `token`, `tokenType`, `expiresIn` y `user`.

### 5.2 Login

```
POST http://localhost:8080/api/auth/login
```

```json
{
  "email": "karla@test.com",
  "password": "12345678"
}
```

Debe responder `200 OK` con un token nuevo.

### 5.3 Petición autenticada

```
GET http://localhost:8080/api/users/me
Authorization: Bearer <TOKEN>
```

Debe responder `200 OK` con el perfil.

### 5.4 Crear un ánimo

```
POST http://localhost:8080/api/moods
Authorization: Bearer <TOKEN>
Content-Type: application/json
```

```json
{
  "rating": 4,
  "note": "Día tranquilo"
}
```

Debe responder `201 Created`.

Consejos para Postman:

- No dejes saltos de línea ni espacios al final de la URL (produce rutas como `/api/auth/register%0A` y un `400`).
- Si ves `ECONNREFUSED`, el backend no está corriendo.
- Si ves `401`, falta el header `Authorization` o el token expiró.

## 6. Ejecutar la app iOS

1. Arranca el backend (secciones 4 y 5) y déjalo corriendo.
2. Abre `front-end/MindCare/MindCare.xcodeproj` en Xcode (macOS).
3. Selecciona un simulador de iPhone.
4. Pulsa **Run**: la app abre en Login; crea una cuenta o inicia sesión.

La app necesita el backend encendido: ánimos, notas, tareas, perfil y estadísticas se guardan en Firestore. El chat todavía usa Gemini directamente.

## 7. Red de la app

- **Simulador iOS**: `APIService` apunta a `http://localhost:8080`, que funciona directamente. `Info.plist` ya incluye la excepción de App Transport Security para `localhost`.
- **iPhone físico**: cambia `baseURL` en `Services/APIService.swift` por la IP LAN de tu PC, por ejemplo `http://192.168.1.50:8080`, y asegúrate de estar en la misma red. Agrega esa IP a la excepción ATS o usa HTTPS.
- Si al iniciar sesión ves "No se pudo conectar con el servidor", revisa que el backend siga corriendo y que la URL sea la correcta.

## 8. Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `PERMISSION_DENIED: Cloud Firestore API has not been used` | API deshabilitada o base no creada | Habilitar la API, crear Firestore y esperar unos minutos |
| `No se pudo inicializar Firebase` | JSON ausente, mal nombrado o inválido | Verificar `src/main/resources/firebase-service-account.json` |
| Arranca pero todo responde `500` | Firestore no accesible | Revisar log; suele ser la API deshabilitada |
| `401` en Postman | Falta token o expiró | Hacer login y enviar `Authorization: Bearer <token>` |
| `400` con `fieldErrors` | Validación | Revisar la regla del campo indicado |
| `ECONNREFUSED 127.0.0.1:8080` | Backend apagado | Ejecutar `mvnw spring-boot:run` |
| La app muestra "No se pudo conectar con el servidor" | Backend apagado o URL incorrecta | Arrancar el backend; revisar `baseURL` en `APIService.swift` |
| Puerto 8080 ocupado | Otro proceso | `netstat -ano | findstr :8080`, cerrar el proceso o cambiar `server.port` |
| Caracteres raros en consola Windows | Codificación de la terminal | Ejecutar `chcp 65001`; no afecta la respuesta UTF-8 de la API |
| El test `contextLoads` no corre | Está `@Disabled` porque requiere Firebase | Ejecutarlo con credenciales o dejarlo deshabilitado |

## 9. Producción

Antes de desplegar:

1. Usar HTTPS.
2. Definir `JWT_SECRET` como variable de entorno (obligatoria, Base64 de al menos 32 bytes).
3. Restringir CORS a los orígenes necesarios.
4. Mantener `firebase-service-account.json` fuera del repositorio y montarlo como secreto.
5. Denegar el acceso directo a Firestore desde clientes.
6. Rotar la API key de Gemini y mover la llamada al backend.
7. Configurar respaldos y alertas en Google Cloud.
