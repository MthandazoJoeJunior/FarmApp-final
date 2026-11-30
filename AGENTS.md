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
