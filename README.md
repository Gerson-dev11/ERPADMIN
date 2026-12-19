# Bazar Sandri

Cliente Flutter para caja y administración. El backend debe tener aplicada la migración de cuentas, los secretos `AUTH_PASSWORD_PEPPER` y `AUTH_SESSION_PEPPER` configurados y el primer administrador creado. La [guía del backend](docs/backend-docs/DOCUMENTACION.MD) incluye esos pasos.

```bash
flutter run
```

Por defecto se conecta a `http://localhost:8080/api`. Para otro servidor, usa `--dart-define=API_BASE_URL=https://tu-servidor/api`.
