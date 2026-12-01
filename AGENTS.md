# AGENTS.md

PROJECT CONTEXT — Easy Farm
- Easy Farm is a Flutter (Dart, SDK 3.x, null-safe) mobile app for Zimbabwean farmers.
- Core concept (must be kept): recommendations are driven by Zimbabwe's agro-ecological (natural) regions I–V.
  Region I >1000 mm/yr; Region II 750–1000 mm (seed houses split it into IIA and IIB); Region III 650–800 mm;
  Region IV 450–650 mm; Region V <450 mm. Region selection lives in lib/select_region/.
- Existing code: lib/select_region/ (manual + automatic region pick), lib/region_plants/ (crops per region),
  lib/plant _screens/ (10 crop guides: maize, wheat, sorghum, millet, groundnuts, soyabeans, sugar beans,
  sunflower, peas, potatoes — planting dates, fertilizer, weed control, diseases), lib/navigation_screens/
  (Contacts, Help & Support/FAQ). Packages: url_launcher, flutter_svg, flutter_fast_forms.
- The app name is "Easy Farm" everywhere it is shown (title bars, splash, launcher label, about, share text).
- Users: smallholder and commercial farmers, often on low-end Android phones with weak or costly data.
  Design for offline-first, small downloads, large touch targets, plain English. Keep strings in one place
  so Shona and Ndebele translations can be added later.
- Never put API keys or secrets in the app. Calls to paid AI or weather services go through the Easy Farm
  backend proxy (built in Prompt 8; until then, use a configurable base URL and mock responses).
- Do not delete existing crop guide content. Move it into the new data layer instead.
- Reference documents are in docs/sources/ (Seed Co Farmers Guide – Grain Crops, Maize Growers Guide,
  Maize Diseases & Nutrient Deficiencies guide, Sugar Bean Agronomy Manual, Wheat Growers Guide,
  Seed Co wheat variety brochure). They are the primary source for crop content. Every fact taken from
  them is stored with its source file and page so a human can check it. Never copy their photos into
  the app without written permission from Seed Co.
- Agronomic advice in the app is guidance, not a guarantee. Every AI result shows a short disclaimer and a
  way to contact a human expert (AGRITEX extension officer or seed company agronomist).
- Work in small commits. After each task run `flutter analyze` and `flutter test` and fix all errors.
  End by listing what you changed, what you could not do, and anything a human must check.

## Notes added after the foundations task (Prompt 1)

- The code has since moved to a feature-first layout: region selection is in `lib/features/region/`,
  crop guides in `lib/features/crop_guides/`, contacts and FAQ in `lib/features/support/`.
  `lib/select_region/`, `lib/region_plants/`, `lib/plant _screens/` and `lib/navigation_screens/` no longer exist.
- Crop content lives in `assets/data/crops.json`, regions in `assets/data/regions.json`.
  Read them through `CropRepository` / `RegionRepository` (`lib/data/repositories/`).
- Source page numbers in `crops.json` are PDF page numbers (the page index in a PDF viewer),
  not the number printed on the page. File names match `docs/sources/`.
- The PDFs in `docs/sources/` are git-ignored (third-party copyright). See `docs/sources/README.md`.
- See `docs/AUDIT.md` for the state of the app before the upgrade.

## Notes added after the redesign task (Prompt 2)

- Dart package is `easy_farm` (was `plant_app`). Android/iOS ids are `com.example.easy_farm` /
  `com.example.easyFarm` — placeholders; pick a real id before publishing.
- Navigation: `lib/app/router.dart` (go_router `StatefulShellRoute.indexedStack`, tabs Home | Crops |
  Scan | Chat | More). Use `context.push` to open a page on top and `context.go` to switch place.
  Back rules live in `lib/core/widgets/navigation_guards.dart` (`BackToHomeTab`, `DoubleBackToExit`,
  `DiscardChangesGuard`). App-bar back arrows call `maybePop` so guards run.
- User settings (region, onboarding, theme) are in `lib/core/settings/app_settings.dart`.
- Provinces in `regions.json` list every natural region they span; the farmer always chooses.
- Theme: `lib/app/theme/` (Material 3, Nunito Sans bundled in `assets/fonts/`). Contrast is tested in
  `test/app/theme_test.dart`; keep it passing when changing colours.
- Regenerate icon/splash: `flutter test tool/generate_brand_assets_test.dart`, then
  `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.
- Regenerate screenshots: `flutter test tool/screenshots_test.dart --update-goldens`.

## Notes added after the weather task (Prompt 3)

- Weather advice engine: `lib/features/weather/domain/` (pure Dart). All thresholds, crop rules and
  advice sentences are in `assets/data/weather_rules.json` — change values there, not in code.
  Tests use the real JSON plus fixtures in `test/fixtures/weather/` (regenerate with
  `dart run tool/make_weather_fixtures.dart`).
- `WeatherRepository` (`lib/features/weather/data/weather_repository.dart`) hides the source.
  Today: Open-Meteo direct (free, no key, CC BY 4.0 — keep the attribution on the weather screen).
  For commercial use or the Easy Farm backend (Prompt 8), implement another `WeatherSource`.
- Farms (location, elevation, soil, irrigation, crops + planting dates) and the rain gauge are in the
  Hive-backed `JsonStore` (`lib/core/storage/json_store.dart`); tests use `MemoryJsonStore`.
- `assets/data/districts.json` coordinates and regions are approximate and need AGRITEX review.
- `flutter_local_notifications` is pinned to 22.x: 23.x needs compileSdk 37 / AGP 9.1.
- Weather alerts are evaluated only while the app is open (no background job yet).

## Notes added after the seed catalogue task (Prompt 4)

- Seed data: `assets/data/seed_varieties.json` is GENERATED by `tool/seed_catalogue/build_seed_catalogue.dart`,
  which also writes `docs/SEED_DATA_TODO.md`. Edit the generator (with a source for every value), then rerun:
  `dart run tool/seed_catalogue/build_seed_catalogue.dart`. Never invent a variety, yield or region fit.
- `regions_dryland` / `regions_irrigated` null = the source does not say; the recommender then never puts the
  variety in the top picks unless nothing confirmed exists, and says the fit is unpublished.
- `active: false` = not on the company's current web list; never recommended, still shown in the full list.
- Recommender (`lib/features/seeds/domain/seed_recommender.dart`) must rank on fit only, never company/brand
  (a test renames companies and checks the order does not change).
- `regions.json` `season_end` values are starting values flagged for agronomist review.

## Notes added after the guide fixes (Dec 2026)

- `crops.json` sections with `"placeholder": true` are the old app's filler text (e.g. "Maize is best planted in
  December" on every crop). Keep them in the data, never show them (`CropGuide.visibleSections`).
- Planting status shown anywhere (crop grid, Home, crop guide) must come from `cropPlantingViewProvider`
  (`lib/features/crop_guides/planting_status.dart`): weather signal when the farm has weather, else the calendar
  ("Planting time" / "Plant soon").
- Crop guide = 3 tabs (How to grow, Diseases, Seed varieties); each tab ends with its sources.
- Disease photos: `assets/images/diseases/`, credits in `crops.json` (`image`) and `docs/IMAGE_CREDITS.md`,
  written by `dart run tool/disease_images.dart`. Only openly licensed photos (Wikimedia Commons); never Seed Co
  photos without written permission. Show the author and licence under every photo.

## Notes added after the Growth check task (Prompt 5)

- Growth check lives in `lib/features/growth/` (domain is pure Dart) and the Scan tab (`lib/features/crop_scan/`).
  Routes are under `/scan/...` (`AppRoutes.planting`, `measure`, `growthResult`, `survey`, `causes`).
- Expected heights and stage markers: `assets/data/growth_benchmarks.json`. Survey questions and diagnosis rules
  (wording, weights, conditions): `assets/data/growth_rules.json` — like weather_rules.json, the farmer-facing survey
  and cause text lives in the JSON, not the ARB file. Add a test case in `test/features/growth/growth_rules_test.dart`
  for every new rule (a test fails otherwise). Open items for an agronomist: `docs/GROWTH_CHECK_REVIEW.md`.
- Never show a height without a reference in the photo (`heightFromPixels` returns null). Crops without benchmarks
  show "No benchmark yet for this crop" — never guess.
- Photos: `preparePhoto` (1280 px long side, JPEG 80, all EXIF incl. GPS removed) runs before storing or uploading.
  Stored on the phone in `growth_photos/` (`FilePhotoStore`); tests use `MemoryPhotoStore`.
- `POST /v1/vision/growth` is mocked in `lib/core/network/mock_backend.dart`; it only pre-places the dots.
- `pumpEasyFarm(overrides: [...])` takes extra provider overrides (photo source/store, vision service).

## Notes added after the Health check task (Prompt 6)

- Health check: `lib/features/health/` (domain is pure Dart), routes `/scan/health`, `/scan/health/result/:id`,
  `/scan/health/symptoms`. Backend contract for Prompt 8: `docs/api/vision_health.md`. Until then the in-app mock
  (`mock_health_backend.dart`) answers and every result says it is a demo.
- The app validates every diagnosis: labels outside the provider candidates (+ healthy/unknown) are dropped.
  Labels map to crops.json via `assets/data/disease_label_map.json`; unmapped ones are logged for review.
- Advice on the result screen comes only from crops.json (`action_now`, `cause`, `prevention`, `threshold`,
  `no_cure`); AI text fills "What we see" only. Spray options: `assets/data/crop_protection.json`: active
  ingredient + timing + safety rules, trade names only when `registration_confirmed`, never doses, `do_not_show`
  entries never appear. Look-alike yes/no questions: `assets/data/health_followups.json`.
- Disease library entries have `kind` (disease/pest/deficiency/disorder), `symptom_tags` (ids in
  `assets/data/symptoms.json`, used by the offline symptom checker), `part_of` (e.g. one ear rot -> `cob_rots`,
  so seed tolerance ratings still apply). `Crop.problems` hides group entries that have children.
- Contacts = expert directory from `assets/data/experts.json` (generic `domain` for a future vet list).
- Offline: scans are saved with state `queued` and sent by `healthQueueRunnerProvider` when connectivity returns
  (while the app is open), then a notification is shown. Tests pass `online:` to `pumpEasyFarm`.
- Open items for a human: `docs/HEALTH_CHECK_REVIEW.md`.

## Notes added after the Chat task (Prompt 7)

- Chat tab = "Easy Farm Assistant": `lib/features/chat/`. Backend contract, grounding, system prompt and guardrails:
  `docs/CHAT.md`. `POST /v1/chat` is Server-Sent Events (`ApiClient.postStream`, `parseSse`); the in-app mock
  (`mock_chat_backend.dart`) answers a few document questions and marks replies as demo.
- Deep links from replies open on the Chat tab's own stack (`chatRoute()` maps `/crops/...` to `/chat/crops/...`,
  etc.), so back returns to the chat. Add a `/chat/...` child route when the assistant gets a new action target.
- History: JsonStore `chat_history_v1`, last 50 kept; only the last 10 turns are sent (`messagesForServer`).
- Offline (no connection or `ChatOffline`): answers from `LocalSearch` over `faq.json`, crop guides and the library.
- FAQ lives in `assets/data/faq.json` (Help & Support and chat); seed-company links in `assets/data/links.json`,
  same slots for every company, alphabetical, never paid placement. Add only checked official pages.
- Voice typing: `speech_to_text` behind the `voiceInput` setting (off by default); `SpeechInput` is faked in tests.
- Chat widget tests: use `waitForReply()` (settle() stops during the pauses between stream events).

## Notes added after the backend and release task (Prompt 8)

- Backend: `backend/` (Dart + shelf, own pubspec; `cd backend && dart test`). Docs: `docs/BACKEND.md`. Claude is
  called over HTTPS (`lib/src/llm/anthropic.dart`); model, effort and provider are env config; secrets only in env.
- `contract/` holds the backend's golden responses. `backend/test/contract_test.dart` writes/compares them
  (`UPDATE_CONTRACT=1 dart test test/contract_test.dart`); `test/integration/backend_integration_test.dart` parses them
  with the app's own code. Change both sides together.
- App with `USE_MOCKS=false` + `API_BASE_URL`: `DeviceTokenInterceptor` registers and sends `X-Device-Token`;
  server errors (`{"error": {code, message}}`) reach the farmer via `ApiError`. Vision calls time out after 20 s.
- Content updates: `lib/features/content/content_updates.dart` checks `/v1/content/manifest` 5 s after start; files
  are sha256-checked and parsed with the app's models before `ContentAssetBundle` serves them instead of the bundle.
  Add a validator there when a new content file is added.
- Retries: `Outbox` (feedback, ratings, deletions) and queued health scans use `retryDelay` back-off; the runner in
  `health_providers.dart` retries on reconnect (forced) and every minute (`retryTickProvider`, off in tests).
- Privacy: consent screen in onboarding (`privacyVersion` in `lib/features/privacy/privacy.dart`; bump it when the
  notice changes), policy text in `assets/legal/privacy_policy.md`, Settings -> Delete my data.
- Journeys: `test/journeys/journeys.dart` runs in `flutter test` and on a phone via
  `integration_test/app_journeys_test.dart`. Release hand-over: `docs/RELEASE_CHECKLIST.md`.
