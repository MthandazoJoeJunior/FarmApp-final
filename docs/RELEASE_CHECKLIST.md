# Release checklist: what a human must confirm before launch

Tick each item and write who checked it and when.

## Content (agronomy)

- [ ] **Seed data reviewed by a seed company agronomist.** Covers
  `assets/data/seed_varieties.json` and every item in
  `docs/SEED_DATA_TODO.md`, including the hidden endosulfan and Benlate
  products.
- [ ] **Growth benchmarks and growth rules reviewed by AGRITEX.** Covers
  `growth_benchmarks.json` and `growth_rules.json`, and the open items in
  `docs/GROWTH_CHECK_REVIEW.md`. Each reviewed rule gets
  `needs_agronomist_review: false`.
- [ ] **Disease library, look-alike questions and crop protection reviewed by
  AGRITEX or a crop protection specialist.** See
  `docs/HEALTH_CHECK_REVIEW.md`. Set `registration_confirmed: true` only for
  products registered in Zimbabwe for that crop and problem.
- [ ] **Weather rules and region season ends reviewed.** Covers
  `weather_rules.json` and `regions.json` `season_end`.
- [ ] **Districts reviewed by AGRITEX.** `districts.json` coordinates and
  regions are approximate.
- [ ] **FAQ: the three original answers checked.** For example, the GMB phone
  numbers in `faq.json`.

## Contacts

- [ ] **Every phone number in the expert directory called and confirmed.**
  Write the date into each entry's `source`. Today there are only 4:
  Easy Farm, Seed Co, Farm & City, AMA.
- [ ] **AGRITEX district offices, plant clinics and research stations added**
  with checked numbers, through the admin CSV import.
- [ ] **Other seed companies' official links confirmed or added** in
  `links.json`: Valley Seeds (Pioneer, Pannar), K2 Seeds and others.

## Legal and privacy

- [ ] **Privacy policy completed.** Fill the `[PLACEHOLDERS]` in
  `assets/legal/privacy_policy.md`: controller, address, privacy email,
  retention periods, cloud region, transfer safeguards. Have it reviewed
  against the Cyber and Data Protection Act. Register with or notify POTRAZ
  as the Act requires.
- [ ] **Privacy policy hosted at a public URL.** Link it in the store listing
  (`docs/STORE_LISTING.md`).
- [ ] **Data safety form completed** from `docs/DATA_SAFETY.md`.
- [ ] **Data processing terms signed or accepted** with Anthropic, Kindwise
  and the cloud host. Check zero or limited retention and no training on the
  data.
- [ ] **Open-Meteo licence matches how Easy Farm earns money.** The free API
  is for non-commercial use only. If Easy Farm earns money (ads,
  subscriptions, paid partners, a commercial operator), buy an Open-Meteo API
  plan and use its customer URL (`OPEN_METEO_BASE` on the backend, or app
  weather via the backend with `WEATHER_VIA_BACKEND=true`). Keep the CC BY 4.0
  attribution on the weather screen either way.
- [ ] **Kindwise terms and pricing accepted.** Set `KINDWISE_USD_PER_CALL`.
- [ ] **Seed Co content permission.** The text comes from Seed Co's guides
  with page references. Confirm that this use is allowed. Seed Co photos are
  not used.
- [ ] **Disease photo licences checked** (`docs/IMAGE_CREDITS.md`).

## Backend and operations

- [ ] **Secrets set in the secret manager:** `LLM_API_KEY`,
  `KINDWISE_API_KEY`, a long random `DEVICE_TOKEN_SECRET`, `ADMIN_TOKEN`.
  None of them are in the app; `test/features/health/health_pipeline_test.dart`
  checks this.
- [ ] **Spend settings set:** `MONTHLY_SPEND_CAP_USD` and `ALERT_WEBHOOK_URL`.
  Send a test alert.
- [ ] **Play Integrity check added at device registration** before a large
  launch (`docs/BACKEND.md` → Device check).
- [ ] **PDF index built on the server**
  (`backend/tool/build_pdf_index.dart`), and the chat test questions answered
  correctly with the real model (`docs/CHAT.md`).
- [ ] **Backups of `DATA_DIR` set up**, or `Store` moved to a managed
  database.
- [ ] **Release build points at the backend:** built with
  `--dart-define=API_BASE_URL=… --dart-define=USE_MOCKS=false`. With mocks on,
  the app shows "Demo answer" and "Demo result".

## App release

- [ ] **Real application id chosen** (now `com.example.easy_farm`) **and
  release signing set up** with an upload key. The release build is
  currently signed with debug keys.
- [ ] **Device tests run and recorded** (`docs/PERFORMANCE_AND_DEVICE_TESTS.md`):
  - cold start under 3 s on a 2 GB phone;
  - 2G, 3G and airplane mode;
  - back behaviour on Android 10 and 14, gesture and button navigation.
- [ ] **Journeys run on a phone:**
  `flutter test integration_test/app_journeys_test.dart -d <device>`.
- [ ] **App size decided.** Optional savings of ~2 MB are listed in the
  performance doc.
- [ ] **"Easy Farm" checked by eye** on the launcher, splash, Home, About and
  the store listing.

## AI costs per 1,000 farmers (estimate, check after a pilot)

**Assumptions:**
- Claude Opus 5.5 at $4 / $20 per million input / output tokens; chat at
  effort `low`, vision at `medium`.
- Photos are 1280 px: about 1,600 input tokens each.
- An active farmer per month: 15 chat messages, 3 health checks (2 photos
  each) and 2 automatic growth measurements.

| Call | Input tokens | Output tokens (incl. thinking) | Cost per call |
|---|---|---|---|
| Chat message (system + up to 6 retrieved entries + context + history) | ~3,300 | ~500 | ~$0.023 |
| Health check (2 photos + candidates + context) | ~4,000 | ~1,200 | ~$0.040 + Kindwise price K |
| Growth "place the dots" (1 photo) | ~2,000 | ~650 | ~$0.021 |

**Total:**
- Per active farmer per month: about **$0.51 + 3·K**.
- Per 1,000 active farmers per month: about **$510 + 3,000·K**.
  - With K = $0.05, about **$660**.
  - Farmers who only read the guides cost nothing.
- **Worst case:** a farmer at the daily limits (100 chat messages and 20 scans
  a day) costs about $3 a day. The per-device limits and the monthly cap
  (`MONTHLY_SPEND_CAP_USD`, default $100) bound this. **Raise the cap before
  launch.** The default pauses paid features at roughly 150–200 active
  farmers.

**Ways to lower it** (measure answer quality on the test questions first):
- Prompt caching of the fixed part of the system prompt.
- `LLM_MODEL=claude-sonnet-5-5`, about half the price.
- Or Claude Haiku 5.5 for chat only, about 40× cheaper.
- Lower `LLM_CHAT_EFFORT`.

**After a pilot:** read the real spend in `/admin` (or the `spend` log lines)
and update this estimate.
