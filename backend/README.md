# Easy Farm backend

A Dart (shelf) service for the Easy Farm app. It provides:
- vision growth and health checks;
- the grounded, streamed chat;
- the weather cache;
- versioned content, with an admin page for agronomists.

The full documentation, including why Dart, the endpoints, configuration,
deployment, privacy and the admin page, is in [`../docs/BACKEND.md`](../docs/BACKEND.md).

```sh
dart pub get && dart test
LLM_PROVIDER=fake DISEASE_PROVIDER=fake SEED_CONTENT_DIR=../assets/data dart run bin/server.dart
```

Secrets (`LLM_API_KEY`, `KINDWISE_API_KEY`, `DEVICE_TOKEN_SECRET`, `ADMIN_TOKEN`)
come only from environment variables or the secret manager. Never put them in
the app or in git.
