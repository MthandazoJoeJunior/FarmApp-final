# Growth check: what an agronomist must check

The Growth check (Scan tab) compares a farmer's measured plant height with
`assets/data/growth_benchmarks.json`. If the crop is behind, it asks a short
survey and ranks likely causes with `assets/data/growth_rules.json`. Both files
can be edited without changing code. Page numbers are PDF page indexes of the
files in `docs/sources/`.

## Benchmarks (`growth_benchmarks.json`)

| Item | Value | Source | Status |
|---|---|---|---|
| Maize height 14 days after emergence | 15–20 cm, about 3 leaves (V3) | Easy Farm brief, not in `docs/sources` | **Confirm** |
| Maize emergence, days after planting (used only when no emergence date) | 7 | none | **Confirm** |
| Days either side of a benchmark that still count | 4 (8 when counted from planting) | none | **Confirm** |
| Band widening when counted from planting | ±15% | none | **Confirm** |
| "Slightly behind" limit | up to 20% below the minimum | Easy Farm brief | Confirm |
| Wheat 3–4 leaf stage | 14–17 days after the germination irrigation | wheat.pdf p8 | p5 of the same guide says "after emergence"; pick one |
| Soyabean stages | germination d1–6, flowering d55–75, pod fill d95–125 (125-day crop) | Agronomy-Manual.pdf p37 | OK |
| Soyabean mature heights | Sequel 83, Status 88, Safari 100, Serenade 102, Spike 105, Squire 105 cm | Agronomy-Manual.pdf p36 | **Safari**: the printed table is out of line; it reads as 100 or 125 cm |
| SC 301 / SC 403 mature height | ~2.2 m / ~2.6 m | Agronomy-Manual.pdf p66 | OK |
| SC Bounty mature height | ~46 cm, bushy | Sugar beans.pdf p2 | OK |
| Groundnut flowering and pegging (gypsum) | 7–8 weeks after planting | Agronomy-Manual.pdf p41 | OK |

**No height benchmarks yet:** wheat, soyabeans, sugar beans, groundnuts,
sorghum, millet, sunflower, peas and potatoes. For these crops the app says "No
benchmark yet for this crop". It still saves the measurements and shows them on
the progress chart. To add a crop's heights, add
`{days_after_emergence, min_height_cm, max_height_cm, expected_leaf_stage, source}`
entries.

## Rules (`growth_rules.json`)

Every rule shows "An agronomist has not yet checked this advice" until
`"needs_agronomist_review": false` is set on it. Please check:

- **Weights and grouping.** The app shows the 3 highest weights, and only one
  cause per `group`.
- **Wording of each cause.** Check "why we think so", "what to do now" and
  "next season" for every cause.
- **`waterlogging` and `soil_crusting`.** These two have the weakest sources.
- **`phosphorus_low_basal` urgency.** It is set to "next season", because
  phosphorus is placed at planting.
- **`low_population` threshold.** It fires below 90% of the crop's minimum
  target from `crops.json`. Maize uses 37,000/ha in dryland Regions IV–V and
  36,000/ha elsewhere.
- **Dry spell.** It means 7 or more dry days in a row in the last ~14 days of
  weather data (threshold from `weather_rules.json`), or a dry spell in the
  forecast.

## Not done yet

- **AGRITEX office numbers by district.** The Contacts screen names the
  farmer's district but has no numbers to show.
- **Health check (Prompt 6) and chat (Prompt 7).** Both are placeholders. The
  chat shows the growth check as context.
- **`POST /v1/vision/growth`.** It is mocked: the mock returns the default dot
  layout with confidence 0.2. Prompt 8 must build it and must never return a
  height without a reference found.
