# Easy Farm backend

The code is in `backend/`: a small Dart service (shelf). Its endpoints are
listed below.

## Why a Dart service (and not Firebase or Supabase)

| Option | Fit for Easy Farm |
|---|---|
| **Dart service (chosen)** | **Same language as the app**, so one team can read both, and the contract tests use the same JSON files (`contract/`). Streaming the chat (Server-Sent Events) is simple. Runs as **one container** (Cloud Run, Fly, a VPS), with no vendor lock-in and no per-function cold starts. All 39 tests run locally with `dart test`, no emulators. |
| Firebase Functions + Firestore + Storage | Gives App Check and Play Integrity "for free". But it needs Node/TypeScript next to Dart, streaming from Functions is awkward, Firestore pricing per read suits this read-heavy content poorly, and local testing needs emulators. |
| Supabase Edge Functions + Postgres | Good database and auth. Edge Functions are Deno/TypeScript (a second language), and device attestation is not built in. |

What the choice costs: device attestation is not built in.
- Today: signed device tokens, plus per-device limits, plus a monthly spend cap.
- Before a large launch: add Google Play Integrity verification at
  registration (see "Device check" below).

## Endpoints

| Endpoint | Device token | What it does |
|---|---|---|
| `POST /v1/device/register` `{install_id}` | no | Issues a signed token: `deviceId.expiry.hmac`, valid 180 days. At most 20 registrations per IP per day. |
| `POST /v1/vision/growth` | yes | The vision model places the reference and plant points (Prompt 5 contract). Points outside the image mean `reference_found: false`. |
| `POST /v1/vision/health` | yes | Disease provider candidates, then the vision model returns strict JSON (Prompt 6 contract). The model's `label` field is an `enum` of the candidates plus `healthy` and `unknown`, and the server checks it again. If the provider says "no plant", the paid vision call is skipped. |
| `POST /v1/chat` | yes | Grounded, streamed chat (Prompt 7 contract, docs/CHAT.md). |
| `GET /v1/weather?lat&lon&kind=forecast\|seasonal` | yes | Open-Meteo cache: ~10 km grid (0.1°), 3-hour TTL. Optional for the app (`WEATHER_VIA_BACKEND=true`). |
| `GET /v1/content/manifest`, `GET /v1/content/{name}` | no | Versioned content: crops, regions, districts, seed_varieties, growth_benchmarks, growth_rules, weather_rules, experts, faq, links, disease_label_map, health_followups, crop_protection, symptoms. |
| `POST /v1/health/feedback`, `/v1/chat/feedback`, `/v1/health/unmapped-labels` | yes | Feedback. Photos are stored only when `keep_photos` is true. |
| `DELETE /v1/device/data` | yes | "Delete my data": the device's kept photos, feedback and counters. |
| `GET /admin` + `/admin/api/*` | admin token | Content editor and CSV import (below). |
| `GET /healthz` | no | Liveness check. |

Errors are always `{"error": {"code", "message"}}`, and the app shows
`message` to the farmer:

| Code | Status | Meaning |
|---|---|---|
| `quota` | 429 | Daily limit reached |
| `spend_cap` | 503 | Monthly cap reached; the service is paused |
| `device` | 401 | Missing or invalid device token |
| `refused` | 422 | The model declined the request |
| `upstream` | 502 | The AI or disease provider failed |
| `not_configured` | 503 | The provider is not set up |

## Configuration (environment variables)

| Variable | Default | Notes |
|---|---|---|
| `LLM_PROVIDER` | `anthropic` | `anthropic` or `fake` (local runs). Add a provider by implementing `LlmProvider` (`lib/src/llm/llm.dart`). |
| `LLM_MODEL` | `claude-opus-5-5` | Any Claude model id. |
| `LLM_API_KEY` (or `ANTHROPIC_API_KEY`) | – | **Secret.** |
| `LLM_CHAT_EFFORT` / `LLM_VISION_EFFORT` | `low` / `medium` | Effort per route: lower is cheaper and faster. |
| `LLM_INPUT_USD_PER_MTOK` / `LLM_OUTPUT_USD_PER_MTOK` | 4 / 20 | For the spend estimate (Claude Opus 5.5 list prices). |
| `DISEASE_PROVIDER` | `kindwise` | `kindwise`, `plantix` (stub: needs a partner agreement and spec) or `fake`. |
| `KINDWISE_API_KEY` | – | **Secret.** Endpoint `https://crop.kindwise.com/api/v1/identification`. |
| `KINDWISE_USD_PER_CALL` | 0 | Set from your Kindwise plan, for the spend cap. |
| `DEVICE_TOKEN_SECRET` | dev value | **Secret.** The server logs a warning while the dev value is used. Changing it signs every phone out once; they re-register automatically. |
| `ADMIN_TOKEN` | unset | **Secret.** The admin API is off when unset. |
| `SCANS_PER_DAY` / `CHAT_PER_DAY` / `WEATHER_PER_DAY` | 20 / 100 / 300 | Per device. |
| `MONTHLY_SPEND_CAP_USD` | 100 | Paid calls return 503 once reached. Alerts fire at 80% and 100%. |
| `ALERT_WEBHOOK_URL` | – | Receives a JSON POST (`{"text": ...}`): Slack, Teams or a mail bridge. |
| `DATA_DIR` | `data` | Counters, spend, kept photos, feedback, published content. Mount a volume. |
| `SEED_CONTENT_DIR` | – | On first start, the app's `assets/data` is published as revision 1 (the Dockerfile sets this). |

**Claude requests:**
- Every call uses the Messages API with `anthropic-version: 2026-10-21`.
- Thinking is adaptive (the model's default).
- Every call sends `output_config.effort`.
- Vision calls use JSON schema output (`output_config.format`).
- Every call has server-side refusal fallbacks (`fallbacks: "default"`,
  beta `server-side-fallback-2026-07-01`). If the model declines, the request
  is retried on Anthropic's recommended fallback model instead of failing.
- To turn fallbacks off, remove `fallbacks` and the beta header in
  `lib/src/llm/anthropic.dart`.

## Run and deploy

```sh
cd backend
dart pub get
dart test                                   # 39 tests, no network
LLM_PROVIDER=fake DISEASE_PROVIDER=fake SEED_CONTENT_DIR=../assets/data dart run bin/server.dart
dart run tool/build_pdf_index.dart          # PDF chunks for the chat (needs pdftotext), into data/
```

**Container.** Build it from the repository root:

```sh
docker build -f backend/Dockerfile -t easy-farm-backend .
```

Deploy to Cloud Run:
- Use one instance with a mounted volume for `DATA_DIR` (or see "Scaling"
  below).
- Put secrets in Secret Manager.
- Set `min-instances=1` to avoid cold starts on the first chat.

**Point the app at it:**

```sh
flutter build appbundle --dart-define=API_BASE_URL=https://<your host> --dart-define=USE_MOCKS=false
```

**Scaling.** `FileStore` is for one instance. For several instances,
implement `Store` (`lib/src/store.dart`) on Firestore, Postgres or Redis.
Counters and spend need atomic increments there.

## Device check

Today, every API call needs a device token signed with HMAC-SHA256.
- The server chooses the device id, so two installs can't share counters.
- Tokens expire after 180 days.
- On a 401 the app re-registers once automatically.

**Before a large launch**, add Play Integrity:
1. The app sends an integrity token with `/v1/device/register`.
2. The server verifies it with Google's `decodeIntegrityToken` API.
3. Registration is refused unless the verdict is `MEETS_DEVICE_INTEGRITY`.

## Privacy on the server

- **Photos:** they exist only in memory while a request runs. They are
  written to `DATA_DIR/consented/<device>/…` only when the farmer agreed
  (`keep_photos: true`).
- **Logs:** one JSON line per request.
  - The device appears only as a one-way hash.
  - `lat`/`lon` are rounded to 2 decimals.
  - Names, phone numbers, emails, message text and images are removed by
    `redact()` (tested).
- **Chat and health requests** carry region, district and crops, never a name
  or phone number.
- **`DELETE /v1/device/data`** removes the device's kept photos, feedback and
  counters.

## Content admin (for agronomists)

**Admin page.** Open `https://<host>/admin` and enter `ADMIN_TOKEN`. For each
content file:
- **Edit** opens the published JSON in an editor.
- **Save draft** checks it: required keys, FAQ and expert fields, and no
  doses in crop protection.
- **Publish** makes it the next revision. The old revision is kept in
  `content/history/`.

**What phones do.** They check the manifest a few seconds after start,
download newer files, verify the sha256, and parse them with the app's own
models before using them. If any step fails, they keep the copy they have.

**Spreadsheet import.** Export the FAQ or experts sheet as CSV and import it;
it becomes a draft. Column names are on the admin page.

The admin page also lists disease-provider labels that are not in
`disease_label_map` yet, so they can be added.
