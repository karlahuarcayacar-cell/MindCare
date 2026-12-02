# Seguridad

## Resumen

| Mecanismo | Implementación |
|---|---|
| Hash de contraseñas | BCrypt (`BCryptPasswordEncoder`) |
| Autenticación | JWT firmado con HMAC, enviado como Bearer |
| Sesiones | Sin estado (`SessionCreationPolicy.STATELESS`) |
| Autorización | Rol del usuario en el token y en el `SecurityContext` |
| Acceso horizontal | Validación de propietario en cada servicio |
| Errores | JSON uniforme, sin filtrar detalles internos |
| Secretos | Variables de entorno o archivos ignorados por Git |

## Autenticación con JWT

### Registro

1. Se valida y normaliza el email (minúsculas y sin espacios).
2. Se comprueba que no exista (`409` si ya está registrado).
3. La contraseña se cifra con BCrypt.
4. Se guarda el usuario en Firestore.
5. Se genera el token y se devuelve en `AuthResponse`.

### Inicio de sesión

1. Se busca el usuario por email.
2. Se compara la contraseña enviada contra `passwordHash` con BCrypt.
3. Si coincide, se genera el token.
4. Si no, se responde `401` con un mensaje genérico ("Correo o contraseña incorrectos").

### Contenido del token

```
Header:  { "alg": "HS256" | "HS384" | "HS512" }
Payload: {
  "sub":   "<userId>",
  "email": "<email>",
  "role":  "USER",
  "iat":   <emitido>,
  "exp":   <expira>
}
```

- Se firma con `app.jwt.secret` usando HMAC; JJWT elige el algoritmo según la longitud de la clave.
- Duración por defecto: 24 horas (`86400000` ms).
- El `sub` es el ID del usuario y se usa para cargarlo en cada petición.

### Filtro de autenticación

`JwtAuthenticationFilter` se ejecuta antes de `UsernamePasswordAuthenticationFilter`:

1. Lee el header `Authorization: Bearer ...`.
2. Verifica firma y expiración con `JwtService`.
3. Extrae el `sub`.
4. Carga el usuario desde Firestore.
5. Registra la autenticación con autoridad `ROLE_<ROL>`.

Los controladores reciben el `userId` con `@AuthenticationPrincipal String userId`.

### Respuesta sin token

Si la ruta es protegida y el token falta o no sirve, `RestAuthenticationEntryPoint` devuelve:

```json
{
  "timestamp": "2026-12-01T22:28:50Z",
  "status": 401,
  "error": "No autorizado",
  "message": "Debes enviar un token JWT válido.",
  "path": "/api/users/me"
}
```

## Autorización

Reglas de `SecurityConfig`:

```java
.requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
.requestMatchers("/api/auth/**", "/error").permitAll()
.anyRequest().authenticated()
```

- Público: registro, login, preflight CORS y manejo de errores.
- Protegido: perfil, estadísticas, ánimos, notas y tareas.
- Roles definidos: `USER` y `ADMIN` (en `Role`).
- No hay endpoints de administración ni `@PreAuthorize` todavía; el rol se guarda y se incluye en el token para uso futuro.

### Acceso horizontal

Cada operación sobre un recurso valida que pertenezca al usuario autenticado:

```java
return noteRepository.findById(noteId)
        .filter(found -> found.getUserId().equals(userId))
        .orElseThrow(() -> new NotFoundException("La nota no existe."));
```

Se responde `404` (no `403`) para no revelar la existencia de recursos ajenos.

## Contraseñas

- Algoritmo: BCrypt.
- Fortaleza por defecto de Spring Security (10 rondas).
- La contraseña nunca se devuelve en respuestas; `UserResponse` no incluye `passwordHash`.
- Reglas de alta: entre 8 y 72 caracteres (límite de BCrypt).
- No hay política de complejidad ni historial de contraseñas.

## Sesiones y CSRF

- La API es sin estado: no se crean sesiones HTTP ni cookies.
- CSRF está deshabilitado porque la autenticación es por header `Authorization`, no por cookies.
- El token no se puede revocar mientras no expire (no hay lista negra ni refresh tokens).

## CORS

Configuración actual:

```java
configuration.setAllowedOriginPatterns(List.of("*"));
configuration.setAllowedMethods(List.of("GET","POST","PUT","PATCH","DELETE","OPTIONS"));
configuration.setAllowedHeaders(List.of("*"));
configuration.setAllowCredentials(true);
```

Es una configuración cómoda para desarrollo, pero **permisiva**. En producción debe limitarse a los dominios reales de la app y de los paneles.

## Manejo de errores

`GlobalExceptionHandler` centraliza las respuestas:

| Excepción | Código |
|---|---|
| `BadRequestException` | 400 |
| `UnauthorizedException` | 401 |
| `NotFoundException` | 404 |
| `ConflictException` | 409 |
| `MethodArgumentNotValidException` | 400 + `fieldErrors` |
| `HttpMessageNotReadableException` | 400 |
| Cualquier otra | 500 genérico (con log del stack trace) |

No se exponen mensajes internos ni trazas al cliente.

## Secretos y configuración

| Secreto | Ubicación | Protección |
|---|---|---|
| Clave de servicio Firebase | `src/main/resources/firebase-service-account.json` | En `.gitignore`; usar `FIREBASE_CREDENTIALS` en producción |
| Secreto JWT | `JWT_SECRET` | Valor por defecto solo para desarrollo |
| API key de Gemini | `GeminiService.swift` (app) | **Riesgo actual**: está embebida en el código |

Buenas prácticas aplicadas:

- `.gitignore` excluye `firebase-service-account.json`.
- El secreto JWT se puede inyectar por variable de entorno.
- Las respuestas no incluyen hashes ni datos sensibles.
- Los errores internos solo se registran en el servidor.

## Sesión en la app iOS

- El JWT se guarda en el **Keychain** (`kSecClassGenericPassword`, servicio `com.MindCare.session`), no en `UserDefaults`.
- `APIService` agrega `Authorization: Bearer <token>` a toda petición autenticada.
- Ante un `401`, borra el token y publica `MindCareUnauthorized`; `SceneDelegate` regresa al Login.
- El cierre de sesión elimina el token del Keychain y limpia el usuario local.
- En desarrollo, `Info.plist` solo permite HTTP para `localhost`; para un iPhone físico se debe configurar la IP y usar HTTPS cuando sea posible.

## Riesgos y deudas de seguridad

| Riesgo | Impacto | Recomendación |
|---|---|---|
| API key de Gemini embebida en la app | Cualquiera puede extraerla y consumir la cuota | Rotarla, quitarla del repo y crear `POST /api/chat` en el backend |
| Secreto JWT por defecto en `application.properties` | Si se despliega sin cambiarlo, se pueden falsificar tokens | Exigir la variable `JWT_SECRET` en producción |
| CORS abierto a cualquier origen | Un sitio podría llamar a la API desde el navegador | Restringir orígenes |
| Sin refresh token ni logout | Un token robado sirve hasta 24 h | Implementar revocación o tokens cortos + refresh |
| Sin límite de intentos de login | Fuerza bruta posible | Rate limiting y bloqueo temporal |
| Sin verificación de email | Cuentas con emails no comprobados | Enviar correo de verificación |
| Sin recuperación de contraseña | Usuario bloqueado si la olvida | Flujo de reset por email |
| Sin eliminación de cuenta | No se cumple el derecho al olvido | `DELETE /api/users/me` con borrado en cascada |
| Usuario y preferencias en `UserDefaults` | Datos poco sensibles, pero legibles con acceso al dispositivo | No guardar allí datos de salud; el JWT ya está en el Keychain |
| Sin HTTPS en desarrollo | Tráfico interceptable en la red local | Usar HTTPS o túnel en pruebas |
| Rol ADMIN sin uso | Superficie de autorización incompleta | Implementar endpoints y `@PreAuthorize` al crear el panel |
| Sin auditoría | No hay traza de acciones sensibles | Registrar eventos de login y cambios |
| Sin tests de seguridad | Regresiones no detectadas | Pruebas de autenticación y autorización |

## Recomendaciones antes de publicar

1. Rotar la API key de Gemini y eliminarla del repositorio y del historial de Git.
2. Definir un `JWT_SECRET` propio por entorno.
3. Restringir CORS.
4. Configurar reglas de Firestore que denieguen el acceso desde clientes.
5. Añadir rate limiting en `/api/auth/**`.
6. Implementar refresh/logout y caducidad corta del access token.
7. Mantener el token en el Keychain en iOS (ya implementado), nunca en `UserDefaults`.
8. Revisar que `firebase-service-account.json` nunca aparezca en el repositorio remoto.
9. Usar HTTPS en cualquier entorno que no sea local.
