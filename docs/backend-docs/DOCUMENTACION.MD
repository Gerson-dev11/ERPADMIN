# 📘 Documentación Técnica de Endpoints, Despliegue y Guía de Integración Frontend
**Backend Frenzos Librería & Facturación Electrónica (DTE El Salvador)**

---

> [!CAUTION]
> ### ⚠️ AVISO CRÍTICO DE SEGURIDAD FISCAL Y PRODUCCIÓN
> Para desarrollo, conserva la configuración fiscal de pruebas y usa la conexión local.
> * **NUNCA cambiar `HACIENDA_AMBIENTE` a `"01"` (Producción):** Debe mantenerse estrictamente en `"00"` (*Ambiente de Pruebas*). Cualquier prueba realizada con valor `01` generará **documentos tributarios reales, vinculantes y con responsabilidad legal directa ante el Ministerio de Hacienda de El Salvador**.
> * **NUNCA descomentar ni usar `DATABASE_URL` (DigitalOcean Producción):** El frontend debe trabajar exclusivamente en local con `DABATASE_URL_LOCAL` contra el contenedor `postgres_frenzos`.
> * Guarda `AUTH_PASSWORD_PEPPER` y `AUTH_SESSION_PEPPER` en la configuración privada del servidor.

---

## 📑 Tabla de Contenidos
1. [Guía de Despliegue y Ejecución del Entorno](#1-guía-de-despliegue-y-ejecución-del-entorno)
   - [1.1. Arquitectura y Contenedores](#11-arquitectura-y-contenedores)
   - [1.2. Tutorial Paso a Paso: Instalación y Respaldo](#12-tutorial-paso-a-paso-instalación-del-entorno-y-restauración-de-base-de-datos)
   - [1.3. Variables de Entorno Clave](#13-variables-de-entorno-clave)
   - [1.4. Comprobación de Salud (Healthcheck)](#14-comprobación-de-salud-healthcheck)
2. [Convenciones Generales para el Frontend](#2-convenciones-generales-para-el-frontend)
   - [2.0. Autenticación y roles](#20-autenticación-y-roles)
   - [2.1. Contrato Flexible y Payloads Dinámicos](#21-contrato-flexible-y-payloads-dinámicos-tolerancia-frontend)
   - [2.2. Manejo de Productos y Docenas (`isDocena`)](#22-manejo-de-productos-y-docenas-isdocena)
   - [2.3. Formato Estándar de Errores](#23-formato-estándar-de-errores)
3. [Catálogo Completo de Endpoints](#3-catálogo-completo-de-endpoints)
   - [Módulo 1: Facturación Electrónica DTE (`/api/facturacion`)](#módulo-1-facturación-electrónica-dte-apifacturacion)
   - [Módulo 2: Clientes (`/api/clientes`)](#módulo-2-clientes-apiclientes)
   - [Módulo 3: Productos e Inventario (`/api/productos`)](#módulo-3-productos-e-inventario-apiproductos)
   - [Módulo 4: Historial y Dashboard (`/api/historial`)](#módulo-4-historial-y-dashboard-apihistorial)
   - [Módulo 5: Contingencia y Recuperación DTE (`/api/contingencia`)](#módulo-5-contingencia-y-recuperación-dte-apicontingencia)
   - [Módulo 6: Notas de Crédito (`/api/notas-credito`)](#módulo-6-notas-de-crédito-apinotas-credito)
   - [Módulo 7: Automatización Autónoma de Reportes y Libros de IVA (Sin Endpoints)](#módulo-7-automatización-autónoma-de-reportes-y-libros-de-iva-sin-endpoints)
   - [Módulo 8: Libros de IVA y Manejo Legal de Facturas Invalidadas](#módulo-8-libros-de-iva-y-manejo-legal-de-facturas-invalidadas)
4. [Lista de Cambios Recomendados para el Frontend](#4-lista-de-cambios-recomendados-para-el-frontend)

---

## 1. Guía de Despliegue y Ejecución del Entorno

### 1.1. Arquitectura y Contenedores
El sistema consta de 3 capas principales:
1. **Base de Datos PostgreSQL:** Base de datos relacional (por defecto `frenzos_local` en puerto `5432`).
2. **Backend API Node.js (Express + Sequelize/Knex):** Expone los servicios REST en el puerto configurado (por defecto `8080` o `3000`). Soporta CORS abierto para cualquier origen del frontend.
3. **Firmador MH (Contenedor Docker):** Ubicado en `Firmador/dockerSinSSL/docker/`. 
   > [!NOTE]
   > El backend cuenta actualmente con **firma nativa en Node.js** (`app/services/auth/mhFirmador.js`) utilizando los certificados locales, por lo que el contenedor del firmador en el puerto `8113` es opcional, pero puede levantarse si se requiere el servicio de soporte.

```mermaid
flowchart LR
    Frontend["Frontend (SPA / React / Angular / Vue)"] -->|HTTP REST / JSON| Backend["Backend Express (:8080)"]
    Backend -->|Sequelize / Knex (:5432)| DB[("PostgreSQL (frenzos_local)")]
    Backend -->|Firma Nativa / Certificado| Firmador["Firmador Criptográfico SHA-512"]
    Backend -->|REST HTTPS| MH["Ministerio de Hacienda (SV)"]
    subgraph Opcional Docker
      FirmadorDocker["svfe-api-firmador (:8113)"]
    end
```

---

### 1.2. Tutorial Paso a Paso: Instalación del Entorno y Restauración de Base de Datos

El repositorio ya incluye el archivo de respaldo completo **`respaldo_frenzos_local.sql`** en la carpeta raíz. Este archivo contiene todas las tablas, esquemas, índices, catálogos de Hacienda, clientes, productos y secuencias necesarios para que el frontend trabaje de inmediato con datos reales.

#### Paso 1: Levantar el Contenedor de PostgreSQL
Abre una terminal en tu máquina y ejecuta uno de los siguientes comandos según el motor que utilices:

* **Si usas Docker:**
  ```bash
  docker run -d --name postgres_frenzos \
    -e POSTGRES_USER=postgres \
    -e POSTGRES_PASSWORD=postgres \
    -e POSTGRES_DB=frenzos_local \
    -p 5432:5432 \
    postgres:16-alpine
  ```

* **Si usas Podman:**
  ```bash
  podman run -d --name postgres_frenzos \
    -e POSTGRES_USER=postgres \
    -e POSTGRES_PASSWORD=postgres \
    -e POSTGRES_DB=frenzos_local \
    -p 5432:5432 \
    docker.io/library/postgres:16-alpine
  ```

> [!NOTE]
> Espera unos 5 a 10 segundos tras ejecutar el comando anterior para permitir que PostgreSQL complete su primer inicio interno antes de restaurar datos.

---

#### Paso 2: Importar el Respaldo (`respaldo_frenzos_local.sql`)
Desde la raíz del proyecto (donde se encuentra el archivo `.sql`), ejecuta:

* **Con Docker:**
  ```bash
  docker exec -i postgres_frenzos psql -U postgres -d frenzos_local < respaldo_frenzos_local.sql
  ```

* **Con Podman:**
  ```bash
  podman exec -i postgres_frenzos psql -U postgres -d frenzos_local < respaldo_frenzos_local.sql
  ```

*(Este proceso toma unos segundos e importará todas las tablas con su información íntegra).*

---

#### Paso 3: Configurar el Archivo de Entorno (`.env`)
Verifica que en tu archivo `.env` tengas configurada la conexión local y el secreto de autenticación:
```env
PORT=8080
DABATASE_URL_LOCAL="postgresql://postgres:postgres@localhost:5432/frenzos_local"
AUTH_PASSWORD_PEPPER="<secreto aleatorio persistente de al menos 32 bytes>"
AUTH_SESSION_PEPPER="<otro secreto aleatorio persistente de al menos 32 bytes>"
HACIENDA_AMBIENTE=00
```

---

#### Paso 4: Preparar el acceso y levantar el backend

Genera dos secretos independientes con `openssl rand -hex 32`. `AUTH_PASSWORD_PEPPER` protege las contraseñas y `AUTH_SESSION_PEPPER` protege los tokens de sesión. Conserva ambos entre reinicios y réplicas. Cambiar el secreto de sesión invalida las sesiones existentes.

Desde la carpeta del backend, con la conexión local configurada:

```bash
npm install
npm run migrate:sequelize
read -r -s -p 'Contraseña del primer administrador: ' sandri_first_password
printf '\n'
printf '%s' "$sandri_first_password" | node scripts/bootstrap-admin.js "Nombre del administrador"
unset sandri_first_password
npm start
```

La contraseña se lee por entrada estándar y debe tener entre 12 y 128 caracteres. El comando de arranque de cuentas solo funciona con la tabla de usuarios vacía. Después, los administradores crean cuentas desde **Usuarios**.

#### Paso 5: Abrir el frontend

Con el backend escuchando en `http://localhost:8080`, abre Flutter e ingresa la contraseña recién asignada. Para un servidor remoto, compila con `--dart-define=API_BASE_URL=https://tu-servidor/api`.

En navegador, sirve Flutter y el API en el mismo sitio para que funcione la cookie de sesión. Si el frontend y el API usan orígenes distintos del mismo sitio, declara los orígenes exactos en `AUTH_WEB_ORIGINS` separados por comas. Por ejemplo, para probar desde `http://localhost:7357` configura ese origen y usa `flutter run -d chrome --web-port=7357`. Android e iOS guardan el token en almacenamiento protegido por el sistema. La caché de listados de Flutter se mantiene en memoria y se borra al cambiar de sesión.

---

#### (Opcional) ¿Cómo generar un nuevo respaldo si haces pruebas y quieres guardarlas?
```bash
# Con Docker:
docker exec -t postgres_frenzos pg_dump -U postgres frenzos_local > respaldo_frenzos_local.sql

# Con Podman:
podman exec -t postgres_frenzos pg_dump -U postgres frenzos_local > respaldo_frenzos_local.sql
```

---

### 1.3. Variables de Entorno Clave (`.env`)
| Variable | Descripción | Valor Típico / Ejemplo |
| :--- | :--- | :--- |
| `PORT` | Puerto HTTP del backend | `8080` |
| `DABATASE_URL_LOCAL` | Conexión local a PostgreSQL | `postgresql://postgres:postgres@localhost:5432/frenzos_local` |
| `HACIENDA_USER` | Usuario autorizado MH (NIT o DUI) | `040801933` |
| `HACIENDA_PASSWORD` | Contraseña API de Hacienda | *(Privada)* |
| `HACIENDA_AMBIENTE` | Ambiente MH (`00`=Pruebas, `01`=Producción) | `00` |
| `HACIENDA_AUTH_URL` | URL de autenticación MH | `https://apitest.dtes.mh.gob.sv/seguridad/auth` |
| `HACIENDA_API_URL` | URL de recepción DTE | `https://apitest.dtes.mh.gob.sv/fesv/recepciondte` |

---

### 1.4. Comprobación de Salud (Healthcheck)

#### `GET /health`
* **Propósito:** Comprueba que la API y la conexión a la base de datos estén operativas.
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "status": "healthy",
    "database": "connected"
  }
  ```
* **Respuesta Error (`500 Internal Server Error`):**
  ```json
  {
    "status": "unhealthy",
    "error": "connection to server at \"localhost\" failed"
  }
  ```

---

## 2. Convenciones Generales para el Frontend

### 2.0. Autenticación y roles

- `POST /api/auth/login` recibe `{"clave":"…"}` y devuelve `data.token`, `data.expiraEn` y `data.usuario`. La contraseña identifica una sola cuenta y es única incluso entre cuentas inactivas.
- El login establece la cookie `frenzos_session` con `HttpOnly`, `SameSite=Strict` y `Secure` en producción. En móvil puedes usar un gestor de cookies persistente con respaldo seguro del sistema o enviar `Authorization: Bearer <token>` guardado en Keychain o Keystore. Una sesión inválida, vencida o revocada devuelve `401`. Una acción fuera del rol devuelve `403`.
- `GET /api/auth/me` devuelve la cuenta actual con `expiraEn` y `POST /api/auth/logout` revoca la sesión. Las sesiones duran 12 horas desde el inicio.
- **Vendedor** puede emitir facturas y créditos fiscales, consultar productos sin costos y consultar, crear o actualizar clientes.
- **Gerente** puede consultar productos, historial y estadísticas. Los endpoints de emisión, notas de crédito, retornos, invalidación y contingencia requieren otros permisos.
- **Administrador** también puede gestionar productos y stock, eliminar clientes, acceder al historial, las devoluciones, las anulaciones y la contingencia, consultar estadísticas y administrar cuentas.
- `GET /api/admin/users` lista cuentas y `POST /api/admin/users` crea una cuenta con `{nombre, rol, clave}`. `PATCH /api/admin/users/:id` cambia su estado con `{activo}`. Desactivar revoca sus sesiones y se requiere al menos un administrador activo.
- `GET /api/admin/stats?mes=AAAA-MM` devuelve cantidades e importes por tipo de DTE para el mes en horario salvadoreño.
- `GET /` y `GET /health` son monitores públicos. Publica la API con HTTPS. En una ventana de un minuto se admiten hasta 10 intentos por IP y 80 por proceso. El bloqueo devuelve `429` y `Retry-After`.

---

### 2.1. Contrato Flexible y Payloads Dinámicos (Tolerancia Frontend)
> [!TIP]
> **El backend ahora procesa y normaliza los payloads dinámicamente.**
> El Frontend puede enviar los datos en cualquiera de las dos formas: el contrato DTE tradicional o el formato natural de sus componentes de UI/formularios, sin riesgo de que la petición sea rechazada por propiedades extra.

El backend gestiona automáticamente las siguientes variaciones:/api

1. **En Productos (`productos`):**
   * **Identificador:** Puedes enviar `sku` o `codigo`.
   * **Descripción:** Puedes enviar `descripcion` o `nombre`.
   * **Precio:** Puedes enviar `precioUni` o `precio`.
   * **Docenas / Empaque:** Puedes enviar `isDocena: true|false` o `unidad_base: "DOCENA"|"UNIDAD"`. Si no se envía ninguna, el backend asume por defecto `false` (unidad suelta).
   * **Campos Visuales Extra:** El frontend puede incluir propiedades como `id`, `total`, `subtotal`, `iva`, `categoria`, etc. El backend las tolera sin arrojar error `400`.

2. **En Receptor (`receptor`):**
   * **Factura Consumidor Final (DTE-01):** El objeto `receptor` es completamente opcional. Para ventas anónimas de mostrador puede omitirse o enviarse como `null`. Si se envía, acepta `telefono`, `correo`, `nombre`, etc.
   * **Crédito Fiscal (DTE-03):** El frontend puede enviar el objeto de cliente completo `{ id, nombre, nit, nrc, direccion, ... }` o simplemente `{ nit: "..." }`. El backend extrae automáticamente el NIT o DUI, valida su existencia en el catálogo y construye la ficha tributaria completa requerida por Hacienda.

3. **En Devoluciones y Retornos (`itemsADevolver`):**
   * Acepta `codigo` o `sku`, `descripcion` o `nombre`, y el correlativo `numItem`.

---

### 2.2. Manejo de Productos y Docenas (`isDocena`)
* **`cantidad`**: Siempre número entero positivo (`1`, `2`, `10`). No se permiten decimales (`1.5`).
* **`isDocena`**: Booleano obligatorio (`true` o `false`).
  * `true`: Se emite como Docena (`uniMedida = 58`), se agrega `(DOCENA)` a la descripción y se descuentan `cantidad * 12` unidades de inventario.
  * `false`: Se emite como Unidad (`uniMedida = 59`) y descuenta `cantidad * 1`.
* **`sku`**: Si el ítem no tiene SKU físico o es venta rápida, enviar `null` o `""`. El sistema no bloqueará la venta, pero no descontará inventario.
* **Precios:**
  * En **Factura Consumidor Final (DTE-01)**: `precioUni` es con **IVA incluido**.
  * En **Crédito Fiscal (DTE-03)**: `precioUni` es **neto (sin IVA)**.

### 2.3. Formato Estándar de Errores (400 / 500)
```json
{
  "ok": false,
  "message": "Error en la estructura de la solicitud.",
  "errores": [
    "El campo 'productos.0.isDocena' es obligatorio y no se envió.",
    "El campo 'receptor.telefono' debe comenzar con 2, 6 o 7"
  ]
}
```

---

## 3. Catálogo Completo de Endpoints

---

### Módulo 1: Facturación Electrónica DTE (`/api/facturacion`)

#### 1. Emitir Factura Consumidor Final (DTE-01 v2)
* **Método y Ruta:** `POST /api/facturacion/procesar-consumidor`
* **Descripción:** Genera, firma nativamente y transmite a Hacienda una Factura a Consumidor Final (DTE-01). En caso de indisponibilidad de Hacienda, pasa automáticamente a contingencia.
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "metodoPago": "EFECTIVO",
    "receptor": {
      "nombre": "JUAN PEREZ",
      "telefono": "78414810",
      "correo": "juan.perez@gmail.com",
      "tipoDocumento": "13",
      "numDocumento": "040801933"
    },
    "productos": [
      {
        "cantidad": 2,
        "sku": "PAPE-0001",
        "descripcion": "CUADERNO ESPIRAL #1",
        "precioUni": 1.50,
        "isDocena": false
      }
    ]
  }
  ```
* **Parámetros:**
  | Campo | Tipo | Obligatorio | Notas |
  | :--- | :--- | :--- | :--- |
  | `metodoPago` | string | **Sí** | `"EFECTIVO"`, `"TRANSFERENCIA"`, `"01"` o `"05"`. |
  | `receptor` | object | **Sí** | Objeto contenedor (sus propiedades internas pueden ser `null`). |
  | `receptor.nombre` | string / null | No | Mínimo 2 caracteres o `null`. |
  | `receptor.telefono` | string / null | No | 8 dígitos iniciando con 2, 6 o 7, o `null`. |
  | `receptor.correo` | string / null | No | Email válido sin espacios, o `null`. |
  | `receptor.tipoDocumento`| string / null | No | `"13"` (DUI), `"36"` (NIT) o `null`. |
  | `receptor.numDocumento` | string / null | No | Dígitos del documento sin guiones, o `null`. |
  | `productos` | array | **Sí** | Lista de al menos 1 ítem. |
  | `productos[].cantidad` | integer | **Sí** | Entero positivo (`> 0`). |
  | `productos[].sku` | string / null | No | SKU existente o `null` para venta rápida. |
  | `productos[].descripcion` | string | **Sí** | Mínimo 5 caracteres. |
  | `productos[].precioUni` | number | **Sí** | Precio unitario con IVA incluido (`> 0`). |
  | `productos[].isDocena` | boolean | **Sí** | `true` para docenas, `false` para unidades. |

* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "estado": "APROBADO",
    "selloRecepcion": "2026B6D9ECA0BDD64503975B4552FF530049BOMD",
    "dteJson": { ... },
    "inventario": {
      "procesados": [{ "sku": "PAPE-0001", "cantidad": 2 }],
      "omitidos": []
    }
  }
  ```

---

#### 2. Emitir Comprobante de Crédito Fiscal (DTE-03 v4)
* **Método y Ruta:** `POST /api/facturacion/procesar-credito-fiscal`
* **Descripción:** Emite un Crédito Fiscal a un cliente contribuyente registrado en el catálogo. Los precios de los productos se envían netos sin IVA (el 13% se calcula automáticamente).
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "metodoPago": "TRANSFERENCIA",
    "receptor": {
      "nit": "11040205431016"
    },
    "productos": [
      {
        "cantidad": 1,
        "sku": "RES-0001",
        "descripcion": "RESMA DE PAPEL BOND CARTA",
        "precioUni": 3.98,
        "isDocena": false
      }
    ]
  }
  ```
* **Parámetros:**
  | Campo | Tipo | Obligatorio | Notas |
  | :--- | :--- | :--- | :--- |
  | `metodoPago` | string | **Sí** | `"EFECTIVO"`, `"TRANSFERENCIA"`, `"01"` o `"05"`. |
  | `receptor` | object | **Sí** | Objeto receptor. |
  | `receptor.nit` | string | **Sí** | NIT o DUI del cliente (debe existir en `/api/clientes`). |
  | `productos` | array | **Sí** | Lista de ítems con cantidades enteras y `isDocena`. |
  | `productos[].precioUni`| number | **Sí** | Precio **neto sin IVA**. |

* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "estado": "APROBADO",
    "codigoGeneracion": "66B61A3E-7112-406F-88C1-4902B51F5FDF",
    "numeroControl": "DTE-03-M001P001-000000000005002",
    "selloRecepcion": "2026B6D9ECA0BDD64503975B4552FF530049BOMD",
    "dteJson": { ... },
    "inventario": { ... }
  }
  ```

---

#### 3. Emitir Nota de Crédito (DTE-05 v4)
* **Método y Ruta:** `POST /api/facturacion/procesar-nota-credito`
* **Ruta Alternativa:** `POST /api/notas-credito/procesar`
* **Descripción:** Aplica una devolución parcial o total sobre un Crédito Fiscal previo (`03`). Restaura automáticamente el stock en el inventario.
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "dteOriginalCodigo": "66B61A3E-7112-406F-88C1-4902B51F5FDF",
    "motivoAnulacion": "Devolución de mercadería por desperfecto",
    "itemsADevolver": [
      {
        "numItem": 1,
        "codigo": "RES-0001",
        "descripcion": "RESMA DE PAPEL BOND CARTA",
        "cantidad": 1
      }
    ]
  }
  ```
* **Parámetros:**
  | Campo | Tipo | Obligatorio | Notas |
  | :--- | :--- | :--- | :--- |
  | `dteOriginalCodigo` | string | **Sí** | UUID v4 del Crédito Fiscal original emitido. |
  | `motivoAnulacion` | string | **Sí** | Texto descriptivo (mínimo 5 caracteres). |
  | `itemsADevolver` | array | **Sí** | Lista de ítems a devolver (mínimo 1). |
  | `itemsADevolver[].numItem` | integer | No | Número correlativo del ítem en la factura original. |
  | `itemsADevolver[].codigo` | string / null| No | SKU o código del producto. |
  | `itemsADevolver[].descripcion` | string | **Sí** | Descripción idéntica a la factura original. |
  | `itemsADevolver[].cantidad` | integer | **Sí** | Cantidad entera a devolver (`<=` saldo no devuelto). |

* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "estado": "PROCESADO",
    "codigoGeneracion": "391669DC-54AD-47BD-8086-524B014EDD07",
    "numeroControl": "DTE-05-M001P001-000000000000001",
    "selloRecepcion": "2026FFFDBF24570D4EC49F06912CF83AB19FIJKA",
    "dteJson": { ... }
  }
  ```

---

#### 4. Invalidar Factura / DTE (Evento de Invalidación v3)
* **Método y Ruta:** `POST /api/facturacion/invalidar-factura`
* **Descripción:** Anula completamente una Factura (`01`) o Crédito Fiscal (`03`) ante Hacienda y devuelve todo el stock al inventario.
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "codigoGeneracion": "66B61A3E-7112-406F-88C1-4902B51F5FDF",
    "tipoAnulacion": "02",
    "motivo": "Error en la digitación del receptor o productos",
    "responsable": "CARLOS LOPEZ",
    "documentoResponsable": "04080193-3"
  }
  ```
* **Parámetros:**
  | Campo | Tipo | Obligatorio | Notas |
  | :--- | :--- | :--- | :--- |
  | `codigoGeneracion` | string | **Sí** | UUID del documento a invalidar. |
  | `tipoAnulacion` | string | No | Por defecto `"02"` (Rescisión / Error). |
  | `motivo` | string | **Sí** | Entre 5 y 200 caracteres. |
  | `responsable` | string | **Sí** | Nombre del cajero/operador (3 a 100 caracteres). |
  | `documentoResponsable` | string | **Sí** | DUI (9 dígitos) o NIT (14 dígitos) del operador. |

* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "estado": "ANULADO",
    "selloRecepcion": "2026INVAL...",
    "dteJson": { ... },
    "inventario": { "procesados": [...], "omitidos": [] }
  }
  ```

---

#### 5. Emitir Evento de Retorno 18 (v1)
* **Método y Ruta:** `POST /api/facturacion/procesar-retorno`
* **Acceso:** sesión de administrador.
* **Descripción:** Registra un retorno de mercadería sobre una venta previa (`01` Consumidor Final o `03` Crédito Fiscal) aprobada. Reintegra automáticamente el stock físico a la base de datos.
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "dteOriginalCodigo": "03868E12-A625-4344-9341-88FC4ECE409D",
    "itemsADevolver": [
      {
        "numItem": 1,
        "codigo": "LIB-0001",
        "descripcion": "CUADERNO ESPIRAL #1 GRANDE",
        "cantidad": 1
      }
    ]
  }
  ```
* **Parámetros:**
  | Campo | Tipo | Obligatorio | Notas |
  | :--- | :--- | :--- | :--- |
  | `dteOriginalCodigo` | string | **Sí** | UUID v4 de la Factura original (`01` o `03`). |
  | `itemsADevolver` | array | **Sí** | Arreglo con al menos 1 ítem a retornar. |
  | `itemsADevolver[].numItem` | integer | No | Número de ítem en la factura original (`1`, `2`, etc.). |
  | `itemsADevolver[].codigo` | string / null | No | SKU del producto si posee. |
  | `itemsADevolver[].descripcion` | string | **Sí** | Descripción del producto devuelto. |
  | `itemsADevolver[].cantidad` | integer | **Sí** | Cantidad entera a retornar (`<=` saldo no retornado). |

> [!IMPORTANT]
> **Validación de Límites en Backend:** El backend consulta automáticamente todos los retornos previos (`eventos_retorno`) de esa factura. Si el frontend intenta enviar una cantidad mayor a lo disponible (`cantidad_original - ya_retornado`), el backend rechazará la transacción con error `400`:
> `"LÍMITE EXCEDIDO: 'CUADERNO ESPIRAL #1 GRANDE'. Cantidad original: 2, ya retornado: 1, máximo disponible: 1."`

* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "estado": "PROCESADO",
    "codigoGeneracion": "885A5516-E509-43FA-8145-E27B6D4D1427",
    "selloRecepcion": "2026RET...",
    "dteJson": { ... }
  }
  ```

---

### Caché de listados

Todos los GET de datos del API admiten sincronización por versión.

| Rutas GET | Vigencia de la caché |
| --- | ---: |
| `/api/clientes` | 120 segundos |
| `/api/productos` | 60 segundos |
| `/api/historial/periodos`, `/api/historial/detalle`, `/api/historial/invalidaciones`, `/api/historial/dashboard`, `/api/historial/notas` | 10 segundos |
| `/api/contingencia/pendientes`, `/api/contingencia/reportados`, `/api/contingencia/rechazados` | 10 segundos |

Las escrituras invalidan los listados relacionados. Los plazos vencen bajo demanda, sin consultas programadas.

Para actualizar en segundo plano, envíe `?version=` en la primera consulta y conserve la versión que devuelva el servidor junto al listado. En las siguientes consultas envíe `version` con ese valor y repita los filtros y la página correspondientes. La respuesta es siempre HTTP 200 para una consulta exitosa y contiene `{ "cambio": true, "version": "...", "data": ... }`. El campo `data` contiene el cuerpo completo habitual del endpoint. Si `cambio` es `false`, conserve el dato local. Si es `true`, sustituya el listado de esa consulta por `data` y guarde la nueva versión para reflejar también ediciones y eliminaciones. Las llamadas que omiten `version` conservan su formato anterior. Con `soloCambios=1` y una versión coincidente, la respuesta incluye solo `cambio` y `version`.

Para invalidar, devolver o corregir un DTE, envíe su identificador al endpoint de la acción. El servidor consulta el original en PostgreSQL antes de actuar.

### Módulo 2: Clientes (`/api/clientes`)

#### 1. Listar Clientes (Paginado o Búsqueda)
* **Método y Ruta:** `GET /api/clientes`
* **Query Params:**
  * `version` *(opcional)*. Envíe `?version=` para iniciar la sincronización o `?version=<versión guardada>` para recibir `cambio`, `version` y el listado en `data`.
  * `search` *(opcional)*: Texto a buscar por nombre, NIT, DUI o NRC.
  * `page` *(opcional, default: `1`)*: Número de página (120 registros por página).
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "clientes": [
      {
        "id_cliente": 1,
        "nombre": "CAJA DE CREDITO DE CONCEPCION BATRES",
        "tipo_cliente": "JURIDICO",
        "nit": "11040205431016",
        "dui": null,
        "registro_contribuyente": "214639",
        "codActividad": "64920",
        "descActividad": "ASOCIACIONES COOPERATIVAS DE AHORRO Y CREDITO...",
        "email": "facturacion@cajabatres.com.sv",
        "telefono": "26284900",
        "departamento": "11",
        "municipio": "25",
        "distrito": "20",
        "complemento": "2A. CALLE ORIENTE NO. 6..."
      }
    ],
    "total": 45,
    "page": 1,
    "totalPages": 1
  }
  ```

---

#### 2. Crear Cliente
* **Método y Ruta:** `POST /api/clientes`
* **Campos requeridos:** `nombre`, `dui`, `departamento`, `municipio`, `distrito` y `direccion` o `complemento`. El DUI acepta nueve dígitos con guion opcional antes del último. Los códigos de ubicación se envían como texto para conservar ceros iniciales.
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "nombre": "DISTRIBUIDORA SANCHEZ S.A. DE C.V.",
    "tipo_cliente": "JURIDICO",
    "dui": "12345678-9",
    "nit": "06140101901011",
    "nrc": "1234567",
    "codActividad": "47743",
    "descActividad": "VENTA AL POR MENOR...",
    "nombreComercial": "DISTRIBUIDORA SANCHEZ",
    "email": "contacto@sanchez.com",
    "telefono": "22223333",
    "departamento": "11",
    "municipio": "25",
    "distrito": "20",
    "complemento": "Calle Principal #10"
  }
  ```
* **Respuesta Exitosa (`201 Created`):**
  ```json
  {
    "ok": true,
    "message": "CLIENTE REGISTRADO",
    "id": 12
  }
  ```

---

#### 3. Actualizar Cliente
* **Método y Ruta:** `PUT /api/clientes/:id`
* **Parámetros de Ruta:** `:id` (ID entero del cliente).
* **Cuerpo de la Petición:** Campos a modificar (`nombre`, `telefono`, `email`, etc.).
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "message": "Actualizado correctamente"
  }
  ```

---

#### 4. Eliminar Cliente
* **Método y Ruta:** `DELETE /api/clientes/:id`
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "message": "Eliminado correctamente"
  }
  ```

---

### Módulo 3: Productos e Inventario (`/api/productos`)

#### 1. Listar Productos y Búsqueda
* **Método y Ruta:** `GET /api/productos`
* **Query Params:**
  * `q` *(opcional)*: Buscar por SKU o nombre.
  * `category` *(opcional, default: `"TODAS"`)*: `"PAPELERIA"`, `"UTILES"`, `"CUADERNOS"`, `"LIBROS"`, `"SERVICIOS"`, `"GENERAL"`.
  * `empaque` *(opcional, default: `"TODOS"`)*: Filtro por tipo de empaque.
  * `page` *(opcional, default: `1`)*: Número de página.
  * `limit` *(opcional, default: `20`)*: Cantidad de resultados por página.
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "data": [
      {
        "id_producto": 15,
        "sku": "PAPE-0001",
        "nombre": "RESMA DE PAPEL BOND CARTA",
        "categoria": "PAPELERIA",
        "unidad_base": "UNIDAD",
        "stock": 120,
        "precio": 4.50
      }
    ],
    "pagination": {
      "total": 150,
      "page": 1,
      "limit": 20,
      "totalPages": 8
    }
  }
  ```

---

#### 2. Crear Producto (Individual o en Lote)
* **Método y Ruta:** `POST /api/productos`
* **Descripción:** Soporta enviar un único objeto o un arreglo de objetos `[...]`. Si no se envía SKU, el backend lo autogenera según la categoría (`PAPE-0001`, `UTIL-0001`, etc.).
* **Cuerpo de la Petición (Objeto Individual):**
  ```json
  {
    "nombre": "BORRADOR DE NATA",
    "categoria": "UTILES",
    "precio": 0.35,
    "stock": 50,
    "unidad_base": "UNIDAD",
    "sku": ""
  }
  ```
* **Cuerpo de la Petición (Lote Array):**
  ```json
  [
    { "nombre": "PRODUCTO A", "precio": 1.00, "stock": 10, "categoria": "GENERAL" },
    { "nombre": "PRODUCTO B", "precio": 2.50, "stock": 2, "unidad_base": "DOCENA", "categoria": "PAPELERIA" }
  ]
  ```
  *(Si `unidad_base: "DOCENA"`, el stock se multiplicará por 12 automáticamente al guardar).*
* **Respuesta Exitosa (`201 Created`):**
  ```json
  {
    "message": "Proceso completado",
    "insertados": 1,
    "fallidos": 0,
    "datos": [
      {
        "sku": "UTIL-0005",
        "nombre": "BORRADOR DE NATA",
        "categoria": "UTILES",
        "unidad_base": "UNIDAD",
        "stock": 50,
        "precio": 0.35
      }
    ],
    "errores": null
  }
  ```

---

#### 3. Actualizar Producto por SKU
* **Método y Ruta:** `PUT /api/productos/:sku`
* **Parámetros de Ruta:** `:sku` (ej. `PAPE-0001`).
* **Cuerpo (Body JSON):** Campos a actualizar (`nombre`, `precio`, `stock`, `categoria`, `unidad_base`).
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "message": "Actualizado correctamente",
    "sku": "PAPE-0001"
  }
  ```

---

#### 4. Añadir Stock Manualmente
* **Método y Ruta:** `PATCH /api/productos/:sku/add-stock`
* **Cuerpo (Body JSON):**
  ```json
  {
    "cantidad": 24
  }
  ```
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "message": "Stock incrementado correctamente",
    "sku": "PAPE-0001",
    "nuevoStock": 144
  }
  ```

---

#### 5. Eliminar Producto por SKU
* **Método y Ruta:** `DELETE /api/productos/:sku`
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "message": "Eliminado correctamente",
    "sku": "PAPE-0001"
  }
  ```

---

### Módulo 4: Historial y Dashboard (`/api/historial`)

#### 1. Historial Cronológico de Períodos
* **Método y Ruta:** `GET /api/historial/periodos`
* **Descripción:** Retorna el agrupamiento de transacciones por año y mes para alimentar selectores de fecha en la UI.
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "historial": [
      {
        "anio": 2026,
        "mes": 10,
        "totalFacturas": 42,
        "totalDinero": "1250.75",
        "label": "Octubre 2026",
        "id_periodo": "2026-10"
      }
    ]
  }
  ```

---

#### 2. Detalle de Documentos por Período
* **Método y Ruta:** `GET /api/historial/detalle`
* **Parámetros opcionales**
  * `anio` y `mes` seleccionan un período fiscal.
  * `desde` y `hasta` acotan la fecha de emisión de forma inclusiva (`YYYY-MM-DD`).
  * `search` busca por nombre, documento del cliente, número de control o UUID. En notas de crédito, también busca por UUID del DTE afectado y motivo.
  * `page` y `limit` controlan la paginación. Por defecto valen `1` y `20`.
* `pagination.totalsByType` informa el total filtrado para cada tipo de DTE (`01`, `03` y `05`).
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "data": {
      "facturas": [
        {
          "id": 5004,
          "tipoDte": "01",
          "codigo_generacion": "A7A67B39-...",
          "numero_control": "DTE-01-M001P001-000000000005004",
          "total": 15.50,
          "emisor": { ... },
          "receptor": { ... },
          "detalles_productos": [
            {
              "numItem": 1,
              "codigo": "LIB-0001",
              "descripcion": "CUADERNO ESPIRAL #1 GRANDE",
              "cantidad": 2,
              "precioUni": 1.50
            }
          ],
          "productos_afectados": [
            {
              "numItem": 1,
              "codigo": "LIB-0001",
              "descripcion": "CUADERNO ESPIRAL #1 GRANDE",
              "cantidad_devuelta": 1,
              "evento_retorno_id": 5000,
              "tipo_ajuste": "RETORNO_18"
            }
          ]
        }
      ],
      "creditos": [
        {
          "id": 5002,
          "tipoDte": "03",
          "codigo_generacion": "66B61A3E-...",
          "numero_control": "DTE-03-M001P001-000000000005002",
          "total": 4.50,
          "productos_afectados": [
            {
              "numItem": 1,
              "cantidad_devuelta": 1,
              "nota_credito_id": 1,
              "tipo_ajuste": "NOTA_CREDITO_05"
            }
          ]
        }
      ]
    }
  }
  ```
  > [!TIP]
  > El arreglo `productos_afectados` contiene tanto las devoluciones por **Notas de Crédito (DTE-05)** como los retornos de mercadería en facturas normales por **Eventos de Retorno (DTE-18)**. El frontend puede calcular la cantidad disponible para devolver restando: `disponible = item.cantidad - sum(productos_afectados.cantidad_devuelta)`.

---

#### 3. Métricas del Dashboard (Ventas Netas)
* **Método y Ruta:** `GET /api/historial/dashboard`
* **Parámetros opcionales:** `hoy` (`YYYY-MM-DD`) e `inicioMes` (`YYYY-MM-DD`). Por defecto se usan la fecha de El Salvador y el primer día de ese mes.
* **Ventas netas:** restan las notas de crédito y los eventos de retorno aprobados o procesados de las ventas FCF y CCF aprobadas. Cada ajuste se registra en la fecha en que se emitió.
* **Actividad de hoy:** `documentosHoy` suma `facturasHoy` y `creditosHoy`, ambos aprobados. `ticketPromedioHoy` divide el importe bruto aprobado entre esos documentos y vale `null` si no hubo ventas aprobadas.
* **Inventario:** `alertasStock` incluye hasta 10 productos con stock inferior a 15. `productosMasVendidos` incluye hasta 5 productos de inventario por unidades físicas vendidas en los últimos 7 días. Una docena cuenta como 12 unidades.
* **Actividad reciente:** `ventasRecientes` incluye hasta 5 facturas o CCF ordenados por fecha y hora de emisión, con su estado actual.
* **Respuesta exitosa (`200 OK`)**:

  ```json
  {
    "ok": true,
    "data": {
      "kpis": {
        "hoy": 145.20,
        "mes": 3420.50,
        "anio": 24320.00,
        "documentosHoy": 12,
        "facturasHoy": 10,
        "creditosHoy": 2,
        "ticketPromedioHoy": 12.50,
        "contingencia": 1,
        "stockCriticoCount": 1
      },
      "alertasStock": [{"nombre": "Cuaderno", "sku": "C-01", "stock": 8}],
      "graficaSemanal": [
        {"fecha": "2026-11-23", "total": 0},
        {"fecha": "2026-11-24", "total": 34},
        {"fecha": "2026-11-25", "total": 75},
        {"fecha": "2026-11-26", "total": -10},
        {"fecha": "2026-11-27", "total": 53},
        {"fecha": "2026-11-28", "total": 42},
        {"fecha": "2026-11-29", "total": 145.20}
      ],
      "productosMasVendidos": [{"nombre": "Cuaderno", "sku": "C-01", "unidades": 24}],
      "ventasRecientes": [
        {
          "numero_control": "DTE-01-M001P001-000000000001234",
          "tipo": "01",
          "estado": "APROBADO",
          "total": "15.00",
          "fecha": "2026-11-29",
          "hora": "14:25:00"
        }
      ]
    }
  }
  ```

---

#### 4. Consultar Invalidaciones (Paginado)
* **Método y Ruta:** `GET /api/historial/invalidaciones`
* **Query Params:** `anio`, `mes`, `tipo_documento`, `cliente`, `desde`, `hasta`, `page` (default 1), `limit` (default 50).
* **Respuesta Exitosa (`200 OK`):** Lista con `facturaOriginal`, `facturaInvalidacion`, totales anulados y paginación.

---

#### 5. Listar Notas de Crédito Procesadas
* **Método y Ruta:** `GET /api/historial/notas`
* **Query Params:** `anio`, `mes`, `cliente`, `desde`, `hasta`.
* **Respuesta Exitosa (`200 OK`):** Lista detallada de notas de crédito con enlace al número de control original afectado y total acumulado.

---

### Módulo 5: Contingencia y Recuperación DTE (`/api/contingencia`)

#### 1. Listar Documentos en Contingencia
* **Método y Ruta:** `GET /api/contingencia/pendientes`
* **Descripción:** Documentos que fallaron en la transmisión inicial y están a la espera de reportar el lote a Hacienda.
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "data": [
      {
        "id": 10,
        "codigo_generacion": "UUID-...",
        "numero_control": "DTE-01-...",
        "estado": "CONTINGENCIA",
        "total_pagar": 12.00,
        "tipo_dte": "01",
        "receptor": "CLIENTE VARIOS"
      }
    ]
  }
  ```

---

#### 2. Reportar Lote de Contingencia
* **Método y Ruta:** `POST /api/contingencia/reportar-evento`
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "nombreResponsable": "CARLOS LOPEZ",
    "numeroDocResponsable": "040801933"
  }
  ```
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "resultados": [
      { "grupo": "2026-10-22_T2", "estado": "ACEPTADO", "sello": "2026CONT..." }
    ]
  }
  ```

---

#### 3. Transmitir Cola Diferida
* **Método y Ruta:** `POST /api/contingencia/transmitir-cola`
* **Descripción:** Una vez reportado el evento, retransmite a Hacienda uno a uno los DTEs que estaban pendientes para obtener su sello definitivo.
* **Respuesta Exitosa (`200 OK`):**
  ```json
  {
    "ok": true,
    "procesados": 3,
    "detalles": [
      { "id": 10, "status": "OK", "uuid": "..." }
    ]
  }
  ```

---

#### 4. Listar DTEs Rechazados por Hacienda
* **Método y Ruta:** `GET /api/contingencia/rechazados`
* **Descripción:** Devuelve documentos rechazados por Hacienda con los errores específicos desglosados y los datos del receptor para poder corregirlos desde el frontend.

---

#### 5. Corregir y Refirmar DTE Rechazado
* **Método y Ruta:** `POST /api/contingencia/corregir-y-refirmar`
* **Cuerpo de la Petición (Body JSON):**
  ```json
  {
    "id": 15,
    "tipo_dte": "03",
    "datosCorregidos": {
      "receptor": {
        "nombre": "NOMBRE CORREGIDO",
        "nit": "11040205431016",
        "nrc": "214639"
      }
    }
  }
  ```

---

### Módulo 6: Notas de Crédito (`/api/notas-credito`)
* **`POST /api/notas-credito/procesar`**: Funciona exactamente igual a `POST /api/facturacion/procesar-nota-credito` (ver Módulo 1).

---

### Módulo 7: Automatización Autónoma de Reportes y Libros de IVA (Sin Endpoints)

> [!IMPORTANT]
> **Operación 100% Autónoma en Segundo Plano**:
> La generación de reportes gerenciales (PDF) y libros fiscales de IVA (CSV) es **completamente autónoma y desatendida**. El frontend **NO necesita consumir ningún endpoint** ni realizar peticiones manuales. El backend programa internamente los cron jobs oficiales para ejecutarse en el servidor bajo la zona horaria de El Salvador (`America/El_Salvador`):

| Tarea Programada | Frecuencia / Horario | Destinatario(s) | Contenido y Función |
| :--- | :--- | :--- | :--- |
| **Libros de IVA Oficiales (CSV)** | **Día 1 de cada mes a las 07:00 AM** (`0 7 1 * *`) | `francogerson28@gmail.com`<br>`despachocontbarrera@gmail.com` *(Despacho Contable)* | Genera y envía automáticamente los libros `CF_<MES>.csv` y `CCF_<MES>.csv` correspondientes al **mes cerrado anterior**. |
| **Reporte Gerencial de Ventas (PDF)** | **Día 1 de cada mes a las 07:30 AM** (`30 7 1 * *`) | `frenzoslibreria@gmail.com`<br>`francogerson28@gmail.com` | Genera y envía el balance mensual neto en PDF y plantilla HTML con el Top 20 productos más vendidos (restando devoluciones de NC y Retornos DTE-18) y alertas de stock crítico (stock ≤ 15). |
| **Respaldo Diario de Base de Datos** | **Todos los días a las 11:50 PM** (`50 23 * * *`) | `frenzoslibreria@gmail.com`<br>`francogerson28@gmail.com` | Ejecuta el dump `.sql` comprimido de PostgreSQL y lo envía por correo electrónico. |

---

### Módulo 8: Libros de IVA y Manejo Legal de Facturas Invalidadas

#### 8.1. Principios Fiscales y Reglas de Integridad
1. **Conservación de la Correlatividad Legal:** El Ministerio de Hacienda de El Salvador y las normas contables prohíben estrictamente eliminar registros de la base de datos o dejar "saltos" en la secuencia correlativa de números de control (ej. `000000000005001`, `000000000005002`, `000000000005003`...).
2. **Inmutabilidad y No Alteración de Totales:** Cuando un DTE es invalidado (`ANULADO` mediante Evento de Invalidación DTE-11), **la factura original permanece intacta en la base de datos** con su `estado = 'ANULADO'` y su bitácora en `invalidaciones_dte`.
3. **Comportamiento en los Libros CSV:**
   * **Libro de Ventas a Consumidor Final (`CF_<MES>.csv`):** El documento invalidado conserva su número de control y código de generación para certificar su lugar en la secuencia, pero todas las columnas de importes monetarios van en **`0.00`**, de modo que al totalizar la columna de ventas no suma ni un solo centavo.
   * **Libro de Ventas a Contribuyentes / Crédito Fiscal (`CCF_<MES>.csv`):** El documento invalidado conserva su correlativo, su sello o etiqueta `ANULADO`, el nombre del receptor se reporta como **`DOCUMENTO INVALIDADO`**, y los campos `totalGravada`, `totalIva` y `totalPagar` se registran estrictamente en **`0.00`**.

---

#### 8.2. Estructura de Columnas y Demostración Concreta del Formato CSV

##### A. Libro de Ventas a Consumidor Final (`CF_<MES>.csv`)
*Delimitado por punto y coma (`;`):*

| # Columna | Campo Técnico | Descripción | Comportamiento en Factura ANULADA |
| :---: | :--- | :--- | :--- |
| **1** | `fecha` | Fecha de emisión en formato `DD/MM/YYYY` | Se conserva la fecha original |
| **2** | `clase_documento` | Constante `'4'` (DTE - Documento Tributario Electrónico) | `'4'` |
| **3** | `tipo_dte` | Constante `'01'` (Factura de Consumidor Final) | `'01'` |
| **4** | `numero_control` | Número de control sin guiones (ej. `DTE01M001P001000000000005001`) | **Se conserva el correlativo consecutivo** |
| **5-7** | `n/a` | Campos de control interno no aplicables | `'N/A';'N/A';'N/A'` |
| **8** | `codigo_generacion` | UUID oficial asignado por el emisor | Se conserva el UUID original |
| **9** | `sello_recepcion` | Sello de validación asignado por Hacienda | Sello de validación o `'ANULADO'` |
| **10-13** | Exentas / No Sujetas | Ventas exentas y no sujetas | `'0';'0';'0'` |
| **14** | `ventas_gravadas` | Importe total gravado local | **`0.00` (En factura activa: total pagar)** |
| **15-19** | Exportaciones | Columnas de exportación y otros rubros | `'0';'0';'0';'0';'0'` |
| **20** | `total_pagar` | Importe total de la operación | **`0.00` (En factura activa: total pagar)** |
| **21-23** | Parámetros finales | Tipo de ingreso y códigos de control fiscal | `'1';'2';'2'` |

###### Demostración Práctica: Escenario de 10 Facturas (2 Invalidadas: 5005 y 5007)
```csv
22/10/2026;4;01;DTE01M001P001000000000005001;N/A;N/A;N/A;9C88B12C-2911-42C4-92EA-2A674E21D192;2026525DE293916A4950AA99DCD6EB8D5699RFXG;;0;0;0;11.70;0;0;0;0;0;11.70;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005002;N/A;N/A;N/A;16331AF4-3982-4FD2-97F4-E120F06D20D2;202671F134076DB240D99C98857A0FDF5B67AWBA;;0;0;0;3.00;0;0;0;0;0;3.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005003;N/A;N/A;N/A;C5F3C9CB-6EC9-4A66-A54D-1E41FA3538AE;2026026C6F93E7524D3A9415C78DCF7D8437KV3X;;0;0;0;3.00;0;0;0;0;0;3.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005004;N/A;N/A;N/A;03868E12-A625-4344-9341-88FC4ECE409D;2026DE7815AA031B499F998F378A73E819A3PMZA;;0;0;0;3.00;0;0;0;0;0;3.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005005;N/A;N/A;N/A;6A0B8715-5C0E-4986-9485-384526B5E0A8;2026B7A4B827CE5C4478998EBC02274F7C30A1RS;;0;0;0;0.00;0;0;0;0;0;0.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005006;N/A;N/A;N/A;E1B2C3D4-5E6F-7A8B-9C0D-1E2F3A4B5C6D;2026AA11BB22CC33DD44EE55FF66001122334455;;0;0;0;8.50;0;0;0;0;0;8.50;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005007;N/A;N/A;N/A;F2A3B4C5-6D7E-8F9A-0B1C-2D3E4F5A6B7C;2026FF99EE88DD77CC66BB55AA44332211009988;;0;0;0;0.00;0;0;0;0;0;0.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005008;N/A;N/A;N/A;A1B2C3D4-E5F6-7A8B-9C0D-E1F2A3B4C5D6;20267788990011223344556677889900AABBCCDD;;0;0;0;15.00;0;0;0;0;0;15.00;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005009;N/A;N/A;N/A;B2C3D4E5-F6A7-8B9C-0D1E-F2A3B4C5D6E7;2026112233445566778899AABBCCDDEEFF001122;;0;0;0;4.25;0;0;0;0;0;4.25;1;2;2
22/10/2026;4;01;DTE01M001P001000000000005010;N/A;N/A;N/A;C3D4E5F6-A7B8-9C0D-1E2F-A3B4C5D6E7F8;20263344556677889900AABBCCDDEEFF11223344;;0;0;0;6.80;0;0;0;0;0;6.80;1;2;2
```

> [!NOTE]
> Observe cómo los correlativos `...0005005` y `...0005007` (invalidados) mantienen exactamente la correlatividad consecutiva requerida por el Ministerio de Hacienda, pero sus montos son **`0.00`** en la columna gravada y total. La suma contable del libro es exactamente **`$55.25`** (`11.70 + 3.00 + 3.00 + 3.00 + 0.00 + 8.50 + 0.00 + 15.00 + 4.25 + 6.80 = 55.25`), garantizando que las 2 facturas anuladas no afecten el total declarado.

---

##### B. Libro de Ventas a Contribuyentes / Crédito Fiscal (`CCF_<MES>.csv`)
*Delimitado por punto y coma (`;`):*

| # Columna | Campo Técnico | Descripción | Comportamiento en Crédito Fiscal ANULADO |
| :---: | :--- | :--- | :--- |
| **1** | `fecha` | Fecha de emisión en formato `DD/MM/YYYY` | Se conserva la fecha original |
| **2** | `clase_documento` | Constante `'4'` (DTE) | `'4'` |
| **3** | `tipo_dte` | Constante `'3'` (Comprobante de Crédito Fiscal) | `'3'` |
| **4** | `numero_control` | Número de control sin guiones (ej. `DTE03M001P001000000000005001`) | **Se conserva el correlativo consecutivo** |
| **5** | `sello_recepcion` | Sello de recepción MH | Sello original o `'ANULADO'` |
| **6** | `codigo_generacion` | UUID del CCF sin guiones | Se conserva el UUID original |
| **7** | `cod_actividad` | Código de actividad económica (`'451'`) | `'451'` |
| **8** | `tipo_transaccion` | Campo de clasificación | `''` |
| **9** | `receptor_nombre` | Razón Social o Nombre del Cliente | **`DOCUMENTO INVALIDADO`** |
| **10-11** | Exentas / No Sujetas | Rubros exentos o no sujetos | `'0';'0'` |
| **12** | `total_gravada` | Venta neta sin IVA | **`0.00` (En CCF activo: total neto)** |
| **13** | `total_iva` | Débito fiscal IVA 13% | **`0.00` (En CCF activo: débito fiscal 13%)** |
| **14-15** | Terceros | Operaciones a cuenta de terceros | `'0';'0'` |
| **16** | `total_pagar` | Importe total facturado (Gravada + IVA) | **`0.00` (En CCF activo: total a pagar)** |
| **17** | `documento_cliente` | NIT o NRC del cliente receptor | NIT/NRC del cliente original |
| **18-20** | Parámetros finales | Parámetros de anexo y operación fiscal | `'1';'2';'1'` |

###### Demostración Práctica: Crédito Fiscal Anulado vs Activo
```csv
22/10/2026;4;3;DTE03M001P001000000000005001;2026A1B2C3D4E5F67890ABCDEF1234567890ABCD;A7A67B393D8348679C4114D6EE76D7BD;451;;LIBRERIA Y PAPELERIA SAN RAFAEL S.A. DE C.V.;0;0;100.00;13.00;0;0;113.00;06140205891024;1;2;1
22/10/2026;4;3;DTE03M001P001000000000005002;2026B6D9ECA0BDD64503975B4552FF530049BOMD;66B61A3E7112406F88C14902B51F5FDF;451;;CAJA DE CREDITO DE CONCEPCION BATRES, SOCIEDAD COOPERATIVA;0;0;3.98;0.52;0;0;4.50;214639;1;2;1
22/10/2026;4;3;DTE03M001P001000000000005003;2026C1D2E3F4A5B678901234567890ABCDEF1234;B8C1D2E3F4A548679C4114D6EE76D7BE;451;;DOCUMENTO INVALIDADO;0;0;0.00;0.00;0;0;0.00;11040205431016;1;2;1
22/10/2026;4;3;DTE03M001P001000000000005004;2026D1E2F3A4B5C678901234567890ABCDEF1235;C9D2E3F4A5B648679C4114D6EE76D7BF;451;;SERVICIOS GRAFICOS INDUSTRIALES S.A. DE C.V.;0;0;50.00;6.50;0;0;56.50;06141208921015;1;2;1
```

> [!NOTE]
> En Crédito Fiscal, el documento invalidado `...0005003`:
> 1. Se rotula como **`DOCUMENTO INVALIDADO`** en lugar del nombre del cliente.
> 2. Sus montos (`totalGravada`, `totalIva` y `totalPagar`) son estrictamente **`0.00`**.
> 3. La secuencia correlativa del establecimiento `M001` y punto de venta `P001` no presenta vacíos ni saltos, cumpliendo con la auditoría fiscal del Ministerio de Hacienda.

---

## 4. Lista de Cambios Recomendados para el Frontend

Para asegurar una integración limpia y sin rechazos de validación:

1. **Eliminar propiedades extra en los payloads DTE (Estricto Zod):**
   * Al emitir `POST /api/facturacion/procesar-consumidor` o `/procesar-credito-fiscal`, enviar **únicamente** los campos autorizados:
     * En cada producto: solo `cantidad`, `sku`, `descripcion`, `precioUni` y `isDocena`. Eliminar propiedades como `subtotal`, `iva`, `descuento`, `categoria`, etc.
     * En `receptor`: para Consumidor Final, solo `nombre`, `telefono`, `correo`, `tipoDocumento`, `numDocumento`. Para Crédito Fiscal, **únicamente** `{ "nit": "..." }`.
2. **Garantizar `isDocena: boolean`:**
   * Asegurar que el formulario o carrito siempre asigne `isDocena: false` por defecto para unidades sueltas, y `true` cuando se seleccione venta por docena.
3. **Flujo de Crédito Fiscal:**
   * El frontend debe verificar que el cliente exista en `/api/clientes` antes de intentar emitir un Crédito Fiscal, ya que el backend buscará la ficha completa en la base de datos a partir del NIT. Si el cliente no existe, guiar al usuario a registrarlo primero con `POST /api/clientes`.
4. **Validación de Teléfono y Correo:**
   * El teléfono de receptores en Consumidor Final debe ser estrictamente de 8 dígitos numéricos comenzando con 2, 6 o 7 (formato El Salvador).
   * El correo electrónico no debe contener espacios en blanco.
5. **Precios IVA Incluido vs. Neto:**
   * Enviar `precioUni` con IVA en Consumidor Final (`01`).
   * Enviar `precioUni` sin IVA en Crédito Fiscal (`03`).
