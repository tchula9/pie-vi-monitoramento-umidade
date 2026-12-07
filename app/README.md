# Umidade do Armazém (app Flutter)

Painel, histórico e alertas das leituras do ESP32 + BME280. Arquitetura em camadas com `flutter_bloc`.

- Rodar com dados simulados: `flutter run --dart-define=USE_MOCK=true` (senha `megapaper`).
- Rodar com o Supabase: `flutter run` (precisa de conta e do `google-services.json` em `android/app/`).
- Testes: `flutter test`.
- APK: `flutter build apk --release --target-platform android-arm64`.

APKs prontos na pasta [`../apk/`](../apk/).
