## todoLife bugreport worker (Cloudflare Workers + D1)

This worker receives **manual bug reports** from the app and stores them in **D1**.

### Endpoints

- `POST /bugreport` — store a bug report (requires API key header)
- `GET /health` — simple health check

### Auth

The app sends header: `x-bugreport-key: <key>`.

Set the same secret in the worker:

```bash
wrangler secret put BUGREPORT_API_KEY
```

### Deploy (example)

From this folder:

```bash
wrangler d1 create todolife_bugreports
wrangler d1 execute todolife_bugreports --file=./schema.sql
wrangler deploy
```

After deploy set app build flags:

```bash
flutter run ^
  --dart-define=BUGREPORT_ENDPOINT=https://<your-worker-domain>/bugreport ^
  --dart-define=BUGREPORT_API_KEY=<same key> ^
  --dart-define=APP_VERSION=2.2.7
```

### View reports in Cloudflare UI

Cloudflare Dashboard:

- **Workers & Pages → your worker → Logs** (see incoming requests)
- **D1 → `todolife_bugreports` → Console / Tables** (browse rows in `bug_reports`)

