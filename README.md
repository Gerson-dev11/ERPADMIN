# ERP empresarial — aplicación de administración

Cliente Flutter para caja y administración del ERP/POS multiempresa. Permite gestionar empresas, usuarios y operaciones, conectado al backend mediante una API.

El backend debe tener aplicada la migración de cuentas, configurados los secretos `AUTH_PASSWORD_PEPPER` y `AUTH_SESSION_PEPPER`, y creado el primer administrador. La [guía del backend](docs/backend-docs/DOCUMENTACION.MD) explica la configuración.

```bash
flutter run --dart-define=API_BASE_URL=https://tu-servidor-de-pruebas/api
```

Revisa la configuración de la URL del backend antes de ejecutar la aplicación y utiliza datos ficticios en demostraciones públicas.

## Versiones Windows de ADMIN

Publica una etiqueta `admin-vX.Y.Z` que coincida con `version:` en `pubspec.yaml`. GitHub Actions genera el instalador definido en el flujo de versiones. La aplicación consulta `/api/app/admin/version` y descarga únicamente las versiones de ADMIN.
