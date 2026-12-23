# Manual Funcional del Sistema de Transmisión DTE

## 1. Propósito
Este documento describe el flujo funcional completo de emisión, firma, transmisión al Ministerio de Hacienda (MH), retransmisión, envío de correo al receptor, ajustes/anulaciones y configuración de plantillas PDF (DTE v2) en **ERPSocios**.

---

## 2. Arquitectura de Aplicaciones y Accesos
* **App Admin (`frontend ADMIN`):** Exclusiva para usuarios `megaadmin`. Autentica únicamente contra `/api/megaadmin/auth/login` y `/api/megaadmin/auth/me`. Permite administrar empresas, ambientes (`00` Pruebas / `01` Producción), credenciales MH y SMTP, DTEs permitidos, correlativos, usuarios y plantillas PDF.
* **App Cliente (`frontend`):** Para operación diaria de cada empresa (`administrador`, `gerente`, `vendedor`): POS, inventario, clientes, facturación, historial y ajustes.

---

## 3. Flujo de Transmisión de Documentos Tributarios Electrónicos (DTE)

### 3.1 Emisión normal (`DTE-01` Factura y `DTE-03` Crédito Fiscal)
1. **Validación de entrada y contexto:** Se verifica sesión, puesto de venta autorizado, ambiente activo (`00` o `01`), actividad económica y `Idempotency-Key`.
2. **Reserva de correlativo y construcción JSON DTE v2:** Se asigna el `numero_control` (`DTE-XX-ESTBPUNT-###############`) y `codigo_generacion` (UUID v4) y se valida contra el esquema oficial del MH. El documento queda registrado en `VALIDADO`.
3. **Firma digital (JWS):** Se firma con el certificado de la empresa (`FIRMADO`). Si falla, pasa a **`Error de firma`** (`ERROR_FIRMA`).
4. **Transmisión a Hacienda:** Se envía el JWS a `/fesv/recepciondte` (`ENVIADO`).
   * Si Hacienda no responde o devuelve error 5xx, queda en **`Pendiente transmisión`** (`PENDIENTE_TRANSMISION`) para permitir retransmisión.
   * Si Hacienda rechaza (4xx), queda en **`Rechazado`** (`RECHAZADO`).
   * Si Hacienda aprueba y devuelve `selloRecibido`, pasa a **`Aprobado`** (`APROBADO`).
5. **Envío de correo al receptor:** Inmediatamente después de quedar **`Aprobado`**, el backend intenta enviar la representación gráfica (HTML) y el JSON del DTE al correo del receptor usando las credenciales SMTP de la empresa (`CredencialesFiscales.obtenerCorreo`):
   * Si el envío es exitoso, el documento pasa directamente a su estado final **`Enviado a receptor`** (`ENVIADO_A_RECEPTOR`).
   * Si no hay correo del receptor, faltan credenciales SMTP o falla el envío, el documento permanece en **`Aprobado`** (`APROBADO`) para poder enviarse manualmente luego.

### 3.2 Retransmisión (`POST /api/facturacion/retransmitir`)
* Aplica a documentos en **`Rechazado`**, **`Error de firma`**, **`Pendiente de firma`** o **`Pendiente transmisión`**.
* **Regla de correlativo:** Siempre conserva el **mismo `numero_control` y el mismo `codigo_generacion`**. Únicamente genera un nuevo `numero_control` cuando el rechazo previo de Hacienda haya sido por número de control duplicado (`codigoMsg === '004'` o mensaje equivalente).
* Al ser aprobado por Hacienda, ejecuta automáticamente el envío de correo al receptor para pasar a **`Enviado a receptor`**.

### 3.3 Envío / Reenvío manual de correo (`POST /api/facturacion/reenviar-correo`)
* Disponible desde la tabla de Facturación (**Enviar correo al receptor** / **Reenviar correo al receptor**) para cualquier documento en estado **`Aprobado`**, **`Enviando representación gráfica`** o **`Enviado a receptor`**.
* Permite confirmar o editar el correo del receptor antes de enviar.
* Al completarse el envío, actualiza el estado directamente a **`Enviado a receptor`** sin estados intermedios.

---

## 4. Catálogo de Estados Visibles en el Frontend

| Estado en DB | Etiqueta en UI | Significado | Acciones disponibles |
| :--- | :--- | :--- | :--- |
| `VALIDADO` | **Validado** | JSON validado contra esquema MH | Ver |
| `FIRMADO` | **Firmado** | Documento firmado digitalmente (JWS) | Ver |
| `PENDIENTE_FIRMA` | **Pendiente de firma** | Pendiente de firma digital | Editar y retransmitir |
| `ERROR_FIRMA` | **Error de firma** | Falló la firma con el certificado | Editar y retransmitir |
| `ENVIADO` | **Transmitido a MH** | Enviado al endpoint de Hacienda | Ver |
| `PENDIENTE_TRANSMISION` | **Pendiente transmisión** | Sin respuesta final de MH; reintentable | Editar y retransmitir |
| `RECHAZADO` | **Rechazado** | Rechazado por Hacienda | Editar y retransmitir |
| `APROBADO` | **Aprobado** | Aprobado por MH; pendiente de envío al receptor | Enviar correo al receptor, Nota/Devolución, Anular |
| `ENVIANDO_REPRESENTACION_GRAFICA` | **Enviando representación gráfica** | Quedó en proceso de envío | Enviar correo al receptor (pasa directo a Enviado a receptor) |
| `ENVIADO_A_RECEPTOR` / `CORREO_ENVIADO` | **Enviado a receptor** | Estado final: aprobado por MH y enviado por correo | Reenviar correo al receptor, Nota/Devolución, Anular |
| `AJUSTADO` | **Ajustado** | CCF ajustado mediante Nota de Crédito (`DTE-05`) | Ver notas, Anular |
| `RETORNADO` | **Retornado** | Factura con devolución (`DTE-18`) | Ver retornos, Anular |
| `INVALIDADO` / `ANULADO` | **Invalidado** / **Anulado** | Documento invalidado ante MH (`DTE-100`) | Ver |

*(Nota: No se manejan los estados `SIMULADO`, `CONTINGENCIA` ni `ESTADO_INCIERTO`.)*

---

## 5. Plantillas PDF (Normativa MH DTE Versión 2)
En **Configuración de Empresa → General, DTEs y Correlativos**, existen **5 plantillas interactivas en tiempo real** que cumplen con los requisitos de representación gráfica Versión 2 del Ministerio de Hacienda para `DTE-01`, `DTE-03`, `DTE-05`, `DTE-18` y `DTE-100`:
1. **Clásica Corporativa (DTE v2)**
2. **Moderna Minimalista (DTE v2)**
3. **Ejecutiva Formal (DTE v2)**
4. **Compacta POS / Media Carta (DTE v2)**
5. **Editorial Lateral (DTE v2)**

Todas incluyen: Versión 2, Código de Generación, Número de Control, Sello de Recepción MH, Modelo de Facturación, Tipo de Transmisión, Fecha/Hora, Moneda (`USD`), Código QR de verificación pública (`admin.factura.gob.sv`), datos completos de emisor y receptor, documento relacionado (cuando aplica), desglose de ítems (`No Suj.`, `Exenta`, `Gravada`), resumen tributario, valor en letras y condición/forma de pago.
