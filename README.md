# Bazar Sandri

Cliente Flutter para caja y administración. El backend debe tener aplicada la migración de cuentas, los secretos `AUTH_PASSWORD_PEPPER` y `AUTH_SESSION_PEPPER` configurados y el primer administrador creado. La [guía del backend](docs/backend-docs/DOCUMENTACION.MD) incluye esos pasos.

```bash
flutter run
```

Por defecto se conecta a `https://frenzos-3iksc.ondigitalocean.app/api`. Para otro servidor, usa `--dart-define=API_BASE_URL=https://tu-servidor/api`.

## Versiones Windows para ADMIN

Usa el repositorio `Gerson-dev11/ERPADMIN`. Publica una etiqueta `admin-vX.Y.Z` que coincida con `version:` en `pubspec.yaml`. GitHub Actions genera `Frenzos-Admin-Setup-X.Y.Z.exe` en Releases. La aplicación consulta `/api/app/admin/version` y descarga únicamente las versiones de ADMIN. El instalador y el ejecutable son distintos de los de clientes.
