# `POST /v1/vision/health`: contract for the Easy Farm backend (Prompt 8)

The app never calls a disease provider or an AI model directly, and it holds
no keys. The backend implements this endpoint in `backend/lib/src/vision.dart`.
With `USE_MOCKS=true`, `lib/features/health/data/mock_health_backend.dart`
answers in the app instead. Every mock answer has
`"mock": true`, and the result screen then says "Demo result … do not act on
this result".

## Request (JSON)

| field | type | notes |
|---|---|---|
| `images` | string[] | 1–3 base64 JPEGs, max 1280 px, EXIF and GPS removed on the phone. The first is the close-up of the worst leaf. |
| `crop` | string | crops.json id, confirmed by the farmer |
| `region` | string? | natural region id, e.g. `IIA` |
| `growth_stage` | string? | e.g. "Day 14 after the crop came up; Start checking for fall armyworm" |
| `weather_summary` | string? | e.g. "Rain in the last 14 days: 12 mm. Dry spell forecast" |
| `keep_photos` | bool | false unless the farmer agreed. If false, delete the images after answering. |
| `mock_scenario` | string? | mock only: `healthy`, `single`, `ambiguous`, `non_plant`, `unmapped`, `unsure` |

## The backend pipeline

1. **Disease provider.** This sits behind a `DiseaseProvider` interface,
   chosen by server config: `DISEASE_PROVIDER=kindwise|plantix`, with the key
   held on the server. It returns candidate labels with probabilities.
2. **Vision LLM.** A vision-capable LLM gets the images, the provider's top
   candidates and the context above. It returns the strict JSON below.
   - It may re-rank the candidates.
   - It may only use labels from the candidate list plus `healthy` and
     `unknown`.
   - It must not give doses, product advice or new labels.
   - It writes plain English for `visible_signs` and `explanation_plain`.
3. **Validation.** Check the JSON against the schema, and drop or flag any
   label outside the candidates (return those in `rejected_labels`). The app
   checks again in `HealthDiagnosis.fromJson`.

## Response (JSON)

```json
{
  "is_plant_visible": true,
  "crop_matches": true,
  "healthy_probability": 0.05,
  "issues": [
    {"label": "Gray leaf spot", "provider_id": "cercospora_zeae_maydis", "probability": 0.82,
     "severity": "low|medium|high", "visible_signs": "…", "explanation_plain": "…"}
  ],
  "candidates": [{"label": "Gray leaf spot", "probability": 0.8, "provider_id": "…"}],
  "follow_up_questions": [{"question": "…", "yes_favours": "<label>", "no_favours": "<label>"}],
  "needs_expert": false,
  "rejected_labels": []
}
```

## What the app does with the response

- **Label mapping.** Labels map to crops.json disease ids via
  `assets/data/disease_label_map.json`. An unmapped label is shown as
  "Possible <label>" with the expert card first. It is logged on the phone and
  sent to `POST /v1/health/unmapped-labels` (`{crop, labels}`).
- **Confidence in words.** Likely (≥ 0.7), possible (≥ 0.4) or unsure. The
  app never shows a percentage.
- **Follow-up questions.** If the top issue is under 0.5, or the top two are
  within 0.15, the app asks up to 3 yes/no questions from
  `assets/data/health_followups.json` and the backend. Each answer moves 0.25
  of weight.
- **Advice.** All advice (why, what to do, prevention) comes from crops.json.
  Spray options come from `assets/data/crop_protection.json`: active
  ingredients and timing only, trade names only when
  `registration_confirmed: true`, and never a dose.

## `POST /v1/health/feedback`

```json
{"scan_id": "…", "crop": "maize", "region": "IIA", "diagnosis": {…}, "follow_up_answers": {"rust_both_sides": false},
 "feedback": {"verdict": "right|wrong|expertSaid", "expert_label": "…", "keep_photos": false, "at": "…"},
 "images": ["<base64>"]}
```

`images` is only present when `keep_photos` is true: the farmer ticked "Easy
Farm may keep these photos to improve crop checks".
