# Aaj kya pakaun

- Test: `flutter test`
- Worker: `cd worker && npx wrangler secret put GEMINI_API_KEY && npx wrangler deploy`
- Run: `flutter run --dart-define=WORKER_URL=https://<your-worker>.workers.dev`
- Android: `flutter build apk --dart-define=WORKER_URL=...`
- Web: `flutter build web --dart-define=WORKER_URL=...`
