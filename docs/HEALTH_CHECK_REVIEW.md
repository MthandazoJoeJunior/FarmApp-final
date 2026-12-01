# Health check: what a human must check

## Disease library (`assets/data/crops.json`)

- **Covered crops.** New entries for maize, sugar beans, soyabeans,
  groundnuts, sorghum and wheat cite a file and PDF page in `docs/sources/`.
  Check the wording of `action_now` (the first steps shown in the Health
  check). It is a plain summary of the guide's management text.
- **Entries marked `needs_agronomist_review`** (shown with `*` in the app):
  - **Herbicide damage (maize):** the guide has only a picture page (p57). The
    symptom text comes from the Phaeosphaeria page.
  - **Bean root rots:** the guides cover damping off and Rhizoctonia only.
    Fusarium, Phytophthora and Pythium root rots are not described.
  - **Bean stem maggot, CMR beetle, cutworm:** the guides give control, not
    symptoms.
  - **Groundnut rust and rosette:** only named in the guides.
  - **Wheat leaf rust, stem rust, powdery mildew, Fusarium head blight,
    take-all:** the wheat guides name these only ("seek professional
    advice"). They have no symptoms, so the offline checker cannot suggest
    them.
- **Potatoes, peas, millet, sunflower:** these crops are not in the documents.
  The existing content is kept and every entry is marked for review.
- **Existing entries that were changed:**
  - **Soyabean rust:** its treatment text, with rates, is from the original
    app. Symptoms now cite Farmers Guide p38.
  - **Frogeye leaf spot:** the source moved from p35 to p38, which has the
    symptoms. p35 is kept as an extra source.
- **Photos:** only the 12 openly licensed Wikimedia photos from the last task.
  The Seed Co guide photos were not used.

## Crop protection (`assets/data/crop_protection.json`)

- **Registration:** every entry has `registration_confirmed: false`, so no
  trade names are shown. An agronomist sets it to true only for products
  registered in Zimbabwe for that crop and problem.
- **Hidden products:** endosulfan (Thiodan, Thionex) and benomyl (Benlate) are
  hidden (`do_not_show`). They are listed in `docs/SEED_DATA_TODO.md`.
- **Fall armyworm table (Farmers Guide p65):** the PDF is printed out of
  line. Check the trade-name pairings marked
  `trade_name_pairing_checked: false`.
- **Maize fungicides:** the Maize Diseases guide gives trade names only
  (Tilt, Amistar, Bravo, Duett, Score, Abacus, Folicur, Ridomil Gold,
  Vanguard, Unix). The active ingredients were taken from other pages of the
  Farmers Guide for Tilt, Score, Bravo and Folicur. Amistar, Duett, Abacus,
  Ridomil Gold, Vanguard and Unix are not listed, because their active
  ingredients are not in `docs/sources`.
- **Harvest intervals:** only the groundnut table gives them.

## Look-alike questions (`assets/data/health_followups.json`)

There are 9 yes/no questions. Each answer moves 0.25 of weight between the
two problems. Check the questions and that weight.

## Experts (`assets/data/experts.json`)

- **Bundled contacts:** only the 4 contacts from the original app (Easy Farm,
  Seed Co, Farm & City, AMA). Confirm they are still right.
- **To add, with checked numbers:**
  - AGRITEX district offices: type `agritex`, with `province` and `district`
    exactly as in `districts.json`.
  - Plant clinics and research stations.
  - WhatsApp numbers.
- **Never guess a number.**

## Photo quality limits (`lib/features/health/domain/photo_quality.dart`)

The limits are sharpness 40 (Laplacian variance on a 256 px copy), brightness
50 out of 255, and a plant share of 12% (excess-green pixels). They were tested
on synthetic images only, so tune them with real phone photos. The farmer can
always choose "Use it anyway".

## Backend (Prompt 8)

See `docs/api/vision_health.md`. Until then, results come from the in-app mock
and are labelled as a demo.
