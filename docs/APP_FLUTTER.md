# App móvil Flutter – Plataforma de pagos GestoPago

Aplicación Flutter (Material 3) para Android, iOS y web. Consume el backend Spring de este
repositorio, que es quien habla con la API de PuntoRed/GestoPago. La app web del proyecto debe
consumir **los mismos endpoints**, así que un usuario entra con las mismas credenciales en ambas.

## 1. Arquitectura

```
App Flutter / Front web  ──HTTPS + JWT──▶  Backend Spring (este repo)  ──AES + JWT GestoPago──▶  PuntoRed
                                              │  PostgreSQL (clientes, cuentas, pagos, catálogo)
                                              └─ Redis (caché del catálogo y del límite de descargas)
Backend Spring ──solo código postal──▶ API Copomex
```

Las credenciales de PuntoRed (distribuidor, dispositivo, llave AES) **solo viven en el backend**,
en variables de entorno. La app nunca las recibe; solo maneja el token de sesión del cliente.

Capas de `app_flutter/lib`:

| Capa | Carpeta | Responsabilidad |
|---|---|---|
| Núcleo | `core/` | Configuración (`API_BASE_URL`), cliente HTTP, errores, sesión, validaciones, formato |
| Datos | `data/models`, `data/repositories` | Modelos con (de)serialización JSON y repositorios: único lugar que conoce las rutas del backend |
| Funcionalidades | `features/` | Pantallas por módulo: `auth`, `catalogo`, `pago`, `historial`, `cuenta`, `home` |
| Compartido | `shared/widgets` | Componentes reutilizables: logotipo, estado del pago, comprobante, vistas de carga/error/vacío |
| App | `app/` | Tema, rutas (`go_router`) y protección de rutas según la sesión |

Estado: `provider` (`SessionController` como `ChangeNotifier` y repositorios inyectados).
Navegación: `go_router` con `StatefulShellRoute` (barra inferior en teléfono, riel lateral desde 840 px).

## 2. Servicios consumidos

| Módulo | Método y ruta | Uso en la app |
|---|---|---|
| Autenticación | `POST /login` | Inicia sesión; devuelve JWT, vigencia y número de cuenta |
| Registro | `POST /clientes` | Alta del cliente y apertura de su cuenta |
| Registro | `GET /nacionalidades` | Catálogo para el formulario de alta |
| Registro | `GET /catalogos/codigos-postales/{cp}` | Estado, municipio, ciudad y colonias vía Copomex |
| Catálogo | `GET /productos` | Catálogo real de GestoPago (servido desde PostgreSQL/Redis) |
| Catálogo | `GET /productos/servicios/{id}/logo` | Logotipo del proveedor (PuntoRed `images/gestopago/servicios/{id}.png`) |
| Catálogo | `GET /productos/servicios/{id}/ayuda-referencia` | Imagen de ayuda de la referencia (PuntoRed `referencias/{id}.jpg`) |
| Pagos | `POST /pagos` (+ `Idempotency-Key`) | Procesa el pago con `sendTx.do` / `confirmTx.do` |
| Pagos | `GET /pagos?pagina=&tamano=` | Historial del cliente autenticado |
| Pagos | `GET /pagos/{id}` | Detalle y estado vigente de una operación propia |
| Cuenta | `POST /cuentas/saldo` | Saldo disponible |
| Seguridad | `POST /2fa/registro`, `POST /2fa/activar`, `POST /2fa/verificar`, `POST /2fa/secreto-dispositivo` | Alta TOTP y habilitación biométrica con verificación TOTP |

Los endpoints de historial, logotipo y ayuda de referencia se agregaron para cubrir los requerimientos
2, 3 y 5. Los logotipos se sirven desde el backend porque PuntoRed no envía encabezados CORS y el front
web no podría descargarlos.

## 3. Cómo se cumple cada requerimiento

1. **Autenticación.** Login con correo y contraseña; registro por pasos con validación local y del backend.
   El domicilio busca colonias, municipio, ciudad y estado al completar el código postal. Ocupación y
   empresa se seleccionan de catálogos configurables en la app. CURP/RFC ofrecen una sugerencia de
   prefijo local; la app no calcula el dígito verificador ni la homoclave, y pide confirmar contra el
   documento oficial.
   En el APK de Android, el JWT se guarda en almacenamiento seguro; en web, iOS y escritorio solo se
   conserva en memoria. Se descarta al vencer o cuando el backend responde `NO_AUTENTICADO`. Cerrar
   sesión borra el token.
2. **Catálogo.** La búsqueda precede a dos selectores encadenados: tipo de servicio y, según la
   categoría elegida, compañía. Los tipos generales se derivan de una clasificación de
   `idCatTipoServicio`, no de cada nombre del campo `servicio`. La compañía agrupa nombres que
   representan variantes de una misma marca (por ejemplo, Telcel Datos y Telcel Pospago), y las
   tarjetas conservan los productos e identificadores originales que se pueden pagar
   (`tipoFront` 1 y 2).
3. **Referencias.** Solo los productos que las requieren muestran la captura. La app valida el formato
   y pide confirmar el dato; no realiza una consulta previa al proveedor. La referencia se envía al
   procesar el pago. Los artículos que no la requieren continúan sin captura.
4. **Pago.** Resumen (servicio, referencia, importe, comisión, total, cuenta y saldo), código de
   seguridad, casilla de autorización y diálogo de confirmación. Resultado diferenciado:
   `APLICADO` = exitoso, `RECHAZADO` = rechazado con devolución, el resto = **sin confirmar**.
   Nunca se muestra como exitoso algo que el servicio no confirmó. La `Idempotency-Key` se conserva
   entre reintentos, así que repetir tras un corte de red no cobra dos veces.
5. **Historial.** Paginado, solo del cliente autenticado (el backend filtra por el token), con logotipo,
   fecha, referencia, importe, folio y estado; el detalle consulta el estado vigente.
6. **Seguridad.** Si la cuenta aún no tiene 2FA, después del login la app exige configurar
   Google Authenticator antes de continuar. La huella puede activarse después desde Mi cuenta, previa
   validación de un código TOTP.
7. **Plataformas.** Material 3, identidad visual bancaria en azul corporativo y diseño adaptable
   (formulario en una o dos columnas, rejilla del catálogo
   según el ancho, barra o riel de navegación). Compila para Android, iOS y web.
8. **Requerimientos técnicos.** GET/POST con JSON, manejo de códigos HTTP (200/202/422/4xx/5xx), validación
   de formularios, excepciones tipadas (`ApiException`), capas separadas y estados de carga/éxito/error.

## 4. Configuración y ejecución

```bash
cd app_flutter
flutter pub get
flutter run -d chrome
```

- Sin `API_BASE_URL`, la app usa `https://prueba-awp-1.onrender.com`.
- Para desarrollo local, define `API_BASE_URL` al compilar, por ejemplo:
  `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8091`
  (`http://10.0.2.2:8091` en el emulador de Android).
- En el backend, `CORS_ORIGENES` lista los orígenes web permitidos (por omisión `localhost` y
  `127.0.0.1` en cualquier puerto). La app móvil no necesita CORS.
- Configura `COPOMEX_TOKEN` únicamente en el entorno del backend para habilitar la búsqueda postal
  ([documentación de Copomex](https://api.copomex.com/documentacion/); el proveedor requiere un token
  activo y consume créditos por consulta). El backend envía a Copomex solo el código postal consultado
  y mantiene la respuesta en caché; nunca expone el token a la app. La migración
  `V8__domicilios_ciudad.sql` agrega la ciudad al domicilio.
- Para pagar, el cliente debe activar antes su código de seguridad en **Mi cuenta → Código de seguridad**.

## 5. Pruebas

- `flutter test`: modelos y reglas de captura, validaciones, cliente HTTP (sobre, errores, 422, sesión
  expirada, sin red), sesión (restaurar, vencer y persistencia limitada a Android), y pantallas
  (login, validación por campo, catálogo y captura de datos de pago).
- Backend (`./gradlew test`): verificación de referencias, historial, proxy de imágenes, CORS y endpoints HTTP.

Escenarios funcionales obligatorios (con el backend desplegado y el catálogo disponible):

| Escenario | Dónde |
|---|---|
| Inicio de sesión web y móvil con el mismo usuario | Pantalla de login |
| Catálogo con logotipos | Servicios |
| Referencia correcta / incorrecta | Datos del pago → Validación de formato |
| Confirmación y resultado del pago | Confirma tu pago → Resultado |
| Historial y detalle desde ambas plataformas | Historial |

Los pagos deben probarse solo con el ambiente y las credenciales de prueba autorizados por PuntoRed.
